--  Run time of the interference check, ported from tools/review8/b/t03.adb
--  (review 8 run-time stress programs).

--  (a) Pins held across delay: H pins X (by-reference actual), signals,
--      delays, waits for an acknowledgement; R, after the signal, tries
--      X := null (Program_Error expected every time), then acknowledges.
--      N rounds: N Program_Errors, 0 releases.
--  (b) A task aborted (abort statement) while holding pins (blocked in a
--      delay loop inside a call holding pins on X and Y): after the abort
--      has completed (T'Terminated), releasing X and Y must succeed (no
--      Program_Error) and free the blocks.
--  (c) ATC storm: select delay D then abort a call holding pins (with a
--      delay inside, so the abortable part is aborted at a delay); after
--      each ATC Pin_Count is 0, and at the end X can be released.
--  Expected (deterministic):
--    a: PE 300 released 0
--    b: released X and Y after abort, pins 0
--    c: ATC 2000 rounds, aborted >0, pin count errors 0, final release ok
with Ada.Exceptions; with Ada.Text_IO; use Ada.Text_IO;
with System.Optional_Pins;
procedure Opt_Rt_B_T03 is
   type Arr is array (1 .. 16) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   X, Y : null or Rec;
   N : constant := 300;

   protected Gate is
      procedure Pinned;
      entry Wait_Pinned;
      procedure Ack;
      entry Wait_Ack;
   private
      P, A : Boolean := False;
   end Gate;
   protected body Gate is
      procedure Pinned is begin P := True; end Pinned;
      entry Wait_Pinned when P is begin P := False; end Wait_Pinned;
      procedure Ack is begin A := True; end Ack;
      entry Wait_Ack when A is begin A := False; end Wait_Ack;
   end Gate;

   procedure Hold (A : in out Arr) is
   begin
      Gate.Pinned;
      delay 0.0005;
      Gate.Wait_Ack;
      A (1) := A (1) + 1;
   end Hold;

   PEs, Rel : Natural := 0;

   task H is
      entry Start;
   end H;
   task body H is
   begin
      accept Start;
      for I in 1 .. N loop
         Hold (X.A);
      end loop;
   exception
      when E : others =>
         Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Error, "H died: "
            & Ada.Exceptions.Exception_Information (E) & " PEs" & PEs'Image & " Rel" & Rel'Image);
   end H;
   task R;
   task body R is
   begin
      for I in 1 .. N loop
         Gate.Wait_Pinned;
         begin
            X := null;
            Rel := Rel + 1;
         exception
            when Program_Error => PEs := PEs + 1;
         end;
         Gate.Ack;
      end loop;
   end R;

   Stop : Boolean := False;
   pragma Atomic (Stop);
   Started : Boolean := False;
   pragma Atomic (Started);

   procedure Spin (A : in out Arr; B : in out Arr) is
   begin
      Started := True;
      loop
         delay 0.001;
         A (2) := B (2);
      end loop;
   end Spin;

   task type Victim;
   task body Victim is
   begin
      Spin (X.A, Y.A);
   end Victim;

   Bad, Aborted : Natural := 0;
   procedure Inner (A : in out Arr) is
   begin
      delay 0.0002;
      A (3) := A (3) + 1;
   end Inner;
begin
   X := (others => <>);
   H.Start;
   while not H'Terminated or else not R'Terminated loop delay 0.01; end loop;
   Put_Line ("a: PE" & PEs'Image & " released" & Rel'Image);

   Y := (others => <>);
   declare
      type VA is access Victim;
      V : constant VA := new Victim;
   begin
      while not Started loop delay 0.001; end loop;
      delay 0.01;
      abort V.all;
      while not V'Terminated loop delay 0.001; end loop;
      X := null;
      Y := null;
      Put_Line ("b: released X and Y after abort, pins"
                & System.Optional_Pins.Pins_In_Use'Image);
   exception
      when Program_Error => Put_Line ("b: SPURIOUS Program_Error");
   end;

   X := (others => <>);
   for I in 1 .. 2000 loop
      select
         delay 0.0001 * (I mod 4);
         Aborted := Aborted + 1;
      then abort
         Inner (X.A);
         Inner (X.A);
      end select;
      if System.Optional_Pins.Pin_Count /= 0 then
         Bad := Bad + 1;
      end if;
   end loop;
   X := null;
   Put_Line ("c: ATC 2000 rounds, aborted " & (if Aborted > 0 then ">0" else "0")
             & ", pin count errors" & Bad'Image & ", final release ok");
end Opt_Rt_B_T03;

--  TEST: run -gnatX0
--  SKIP-WITH: -gnatp the program waits for the Program_Error of the interference check, which -gnatp suppresses
--  OUTPUT: a: PE 300 released 0
--  OUTPUT: b: released X and Y after abort, pins 0
--  OUTPUT: c: ATC 2000 rounds, aborted >0, pin count errors 0, final release ok
