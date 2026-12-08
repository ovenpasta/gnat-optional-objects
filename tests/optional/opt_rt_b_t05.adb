--  Run time of the interference check, ported from tools/review8/b/t05.adb
--  (review 8 run-time stress programs).

--  Entry-call forms holding pins on a by-reference actual (X.A):
--  (a) timed entry call to a task entry that requeues with abort onto a
--      closed protected entry; while the call is queued, a third task
--      tries to release X inside a protected procedure of the same object
--      (so the attempt is ordered with the queuing/cancellation): PE
--      expected each round; then the call times out (cancelled), the pin
--      is removed, and a release afterwards succeeds.
--  (b) same, but the protected procedure opens the barrier after the
--      failed release: the requeued call is served.
--  (c) entry family and conditional entry call: the accept body (in the
--      server task) tries to release X: PE inside the accept body.
--  Expected (deterministic):
--    a: rounds 30 PE 30 timed out 30 served 0
--    b: rounds 30 PE 30 timed out 0 served 30
--    c: family PE 30 accepted 30
--    end: release ok, pins in use 0
with Ada.Text_IO; use Ada.Text_IO;
with System.Optional_Pins;
procedure Opt_Rt_B_T05 is
   type Arr is array (1 .. 16) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   X : null or Rec;

   PEs, Timed, Served, Fam_PE, Accepted : Natural := 0;
   pragma Atomic (PEs); pragma Atomic (Timed); pragma Atomic (Served);
   pragma Atomic (Fam_PE); pragma Atomic (Accepted);

   protected PO is
      entry Slow (A : in out Arr);
      procedure Try_Release (Open_After : Boolean; Did : out Boolean);
   private
      Open : Boolean := False;
   end PO;
   protected body PO is
      entry Slow (A : in out Arr) when Open is
      begin
         Open := False;
         A (1) := A (1) + 1;
      end Slow;
      procedure Try_Release (Open_After : Boolean; Did : out Boolean) is
      begin
         Did := False;
         if Slow'Count > 0 then
            Did := True;
            begin
               X := null;
               Put_Line ("released while queued (WRONG)");
            exception
               when Program_Error => PEs := PEs + 1;
            end;
            if Open_After then
               Open := True;
            end if;
         end if;
      end Try_Release;
   end PO;

   type Index is range 1 .. 3;
   task S is
      entry Req (A : in out Arr);
      entry Fam (Index) (A : in out Arr);
   end S;
   task body S is
   begin
      loop
         select
            accept Req (A : in out Arr) do
               requeue PO.Slow with abort;
            end Req;
         or
            accept Fam (2) (A : in out Arr) do
               begin
                  X := null;
                  Put_Line ("released in accept (WRONG)");
               exception
                  when Program_Error => Fam_PE := Fam_PE + 1;
               end;
               A (2) := A (2) + 1;
            end Fam;
         or
            terminate;
         end select;
      end loop;
   end S;

   Rounds : constant := 30;
   Go_Rel : Boolean := False;
   pragma Atomic (Go_Rel);
   Open_After : Boolean := False;
   pragma Atomic (Open_After);

   task R is
      entry Start;
   end R;
   task body R is
      Did : Boolean;
   begin
      loop
         select
            accept Start;
         or
            terminate;
         end select;
         loop
            PO.Try_Release (Open_After, Did);
            exit when Did;
            delay 0.0001;
         end loop;
      end loop;
   end R;

begin
   X := (others => <>);
   for Phase in 1 .. 2 loop
      PEs := 0; Timed := 0; Served := 0;
      Open_After := Phase = 2;
      for I in 1 .. Rounds loop
         R.Start;
         select
            S.Req (X.A);
            Served := Served + 1;
         or
            delay 0.05;
            Timed := Timed + 1;
         end select;
      end loop;
      Put_Line ((if Phase = 1 then "a" else "b") & ": rounds" & Rounds'Image
                & " PE" & PEs'Image & " timed out" & Timed'Image
                & " served" & Served'Image);
   end loop;

   for I in 1 .. Rounds loop
      loop
         select
            S.Fam (2) (X.A);
            Accepted := Accepted + 1;
            exit;
         else
            delay 0.0001;
         end select;
      end loop;
   end loop;
   Put_Line ("c: family PE" & Fam_PE'Image & " accepted" & Accepted'Image);
   X := null;
   Put_Line ("end: release ok, pins in use"
             & System.Optional_Pins.Pins_In_Use'Image);
end Opt_Rt_B_T05;

--  TEST: run -gnatX0
--  OUTPUT: a: rounds 30 PE 30 timed out 30 served 0
--  OUTPUT: b: rounds 30 PE 30 timed out 0 served 30
--  OUTPUT: c: family PE 30 accepted 30
--  OUTPUT: end: release ok, pins in use 0
