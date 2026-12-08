--  Run time of the interference check, ported from tools/review8/b/t01.adb
--  (review 8 run-time stress programs).

--  Three tasks. (a) H holds a pin (by-reference actual X.A) and is blocked
--  on an entry call (Gate.Wait) while R, synchronised with H (H signalled
--  it before blocking), releases X: Program_Error in R, X unchanged, H
--  then reads the block. (b) The same, with the release done by a third
--  task inside an accept body nested in a rendezvous of H.
--  Expected output (deterministic):
--    a: R Program_Error, H reads 1, X set
--    b: T3 Program_Error, H reads 1, X set
--    end: X released, pins 0
with Ada.Text_IO; use Ada.Text_IO;
with System.Optional_Pins;
procedure Opt_Rt_B_T01 is
   type Arr is array (1 .. 64) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   X : null or Rec;

   protected Gate is
      procedure Pinned;
      entry Wait_Pinned;
      procedure Open;
      entry Wait;
   private
      P, O : Boolean := False;
   end Gate;
   protected body Gate is
      procedure Pinned is begin P := True; end Pinned;
      entry Wait_Pinned when P is begin P := False; end Wait_Pinned;
      procedure Open is begin O := True; end Open;
      entry Wait when O is begin O := False; end Wait;
   end Gate;

   Got : array (1 .. 2) of Integer := (others => 0);
   --  Written by H in Use_A, read by the main task after Read.Wait; H
   --  calls Read.Signal when Use_A has returned, i.e. after the pin on X
   --  is removed, so that the final release of X by the main task cannot
   --  fail. (Got used to be a Volatile polled by the main task: Volatile
   --  is no synchronization (RM 9.10, C.6), ThreadSanitizer reported the
   --  data race; the poll did not order the output of R and T3 with that
   --  of the main task (drd reported the race in Ada.Text_IO), nor the
   --  unpin with the final release (Program_Error, seen once in 5 runs as
   --  soon as the poll was replaced by an entry).)

   protected Read is
      procedure Signal;
      entry Wait;
   private
      Done : Boolean := False;
   end Read;
   protected body Read is
      procedure Signal is begin Done := True; end Signal;
      entry Wait when Done is begin Done := False; end Wait;
   end Read;

   procedure Use_A (A : in out Arr; K : Positive) is
   begin
      Gate.Pinned;
      Gate.Wait;           --  blocked holding the pin
      Got (K) := A (64);
   end Use_A;

   task H is
      entry Go (K : Positive);
   end H;
   task body H is
      K : Positive;
   begin
      loop
         select
            accept Go (K : Positive) do H.K := Go.K; end Go;
         or terminate;
         end select;
         if K = 1 then
            Use_A (X.A, 1);
         else
            T3_Call : declare
            begin
               Use_A (X.A, 2);
            end T3_Call;
         end if;
         Read.Signal;   --  after the call: the pin on X is removed
      end loop;
   end H;

   task R is
      entry Go;
   end R;
   task body R is
   begin
      loop
         select
            accept Go;
         or terminate;
         end select;
         Gate.Wait_Pinned;
         begin
            X := null;
            Put_Line ("a: R released (WRONG)");
         exception
            when Program_Error => Put ("a: R Program_Error");
         end;
         Gate.Open;
      end loop;
   end R;

   task T3 is
      entry Release;
   end T3;
   task body T3 is
   begin
      accept Release do
         begin
            X := null;
            Put_Line ("b: T3 released (WRONG)");
         exception
            when Program_Error => Put ("b: T3 Program_Error");
         end;
      end Release;
   end T3;

   task T2 is
      entry Relay;
   end T2;
   task body T2 is
   begin
      accept Relay do
         T3.Release;     --  nested rendezvous
      end Relay;
      Gate.Open;
   end T2;

begin
   X := (A => (others => 1));
   H.Go (1);
   R.Go;
   delay 0.0;
   Read.Wait;
   Put_Line (", H reads" & Got (1)'Image & ", X " & (if X = null then "null" else "set"));

   H.Go (2);
   Gate.Wait_Pinned;
   T2.Relay;
   Read.Wait;
   Put_Line (", H reads" & Got (2)'Image & ", X " & (if X = null then "null" else "set"));
   X := null;
   Put_Line ("end: X released, pins" & System.Optional_Pins.Pin_Count'Image);
end Opt_Rt_B_T01;

--  TEST: run -gnatX0
--  SKIP-WITH: -gnatp the program waits for the Program_Error of the interference check, which -gnatp suppresses
--  VALGRIND-TASKING
--  OUTPUT: a: R Program_Error, H reads 1, X set
--  OUTPUT: b: T3 Program_Error, H reads 1, X set
--  OUTPUT: end: X released, pins 0
