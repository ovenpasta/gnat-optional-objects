--  Run time of the interference check, ported from tools/review8/b/t11.adb
--  (review 8 run-time stress programs).

--  Detach / last-unpin protocol under contention: in each round, 4 holder
--  tasks pin the same block (E.O, by-reference actual; holders 3 and 4
--  pin it twice, nested), then the main task releases it implicitly
--  (assignment of E, which finalizes the old E.O: Detach), gets
--  Program_Error, and opens the gate: the holders remove their pins at the
--  same time; exactly one of them must finalize and free the block. In odd
--  rounds the main task also holds a pin itself during the release.
--  Expected (deterministic):
--    rounds 500 PE 500 finalized once 500 (bad 0)
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Opt_Rt_B_T11 is
   Finalized : Natural := 0;
   pragma Atomic (Finalized);
   protected Fin is
      procedure Inc;
      function Get return Natural;
   private
      N : Natural := 0;
   end Fin;
   protected body Fin is
      procedure Inc is begin N := N + 1; end Inc;
      function Get return Natural is (N);
   end Fin;
   type Ctl is new Ada.Finalization.Controlled with null record;
   overriding procedure Finalize (C : in out Ctl);
   overriding procedure Finalize (C : in out Ctl) is
   begin
      Fin.Inc;
   end Finalize;

   type Arr is array (1 .. 32) of Integer;
   type Rec is record
      A : Arr := (others => 1);
      C : Ctl;
   end record;
   type Base is tagged record
      I : Integer := 0;
   end record;
   type Ext is new Base with record
      O : null or Rec;
   end record;
   E : Ext;

   Holders : constant := 4;
   protected Gate is
      procedure Pinned;
      entry Wait_All_Pinned;
      procedure Open;
      entry Wait;
      procedure Done;
      entry Wait_All_Done;
   private
      P, D : Natural := 0;
      O : Boolean := False;
   end Gate;
   protected body Gate is
      procedure Pinned is begin P := P + 1; end Pinned;
      entry Wait_All_Pinned when P = Holders is begin P := 0; end Wait_All_Pinned;
      procedure Open is begin O := True; end Open;
      entry Wait when O is begin null; end Wait;
      procedure Done is begin D := D + 1; end Done;
      entry Wait_All_Done when D = Holders is begin D := 0; O := False; end Wait_All_Done;
   end Gate;

   Seen : array (1 .. Holders) of Integer := (others => 0);
   --  What each holder read from the block after the release (one
   --  component per holder: the holders run at the same time after
   --  Gate.Open, so they only read the block, which stays valid while they
   --  hold their pins; they used to write A (2) concurrently, a data race
   --  of the test itself, reported by ThreadSanitizer and helgrind)

   procedure Use_2 (A, B : in out Arr; Id : Positive) is
   begin
      Gate.Pinned;
      Gate.Wait;
      Seen (Id) := A (2) + B (3);
   end Use_2;
   procedure Use_1 (A : in out Arr; Id : Positive) is
   begin
      Gate.Pinned;
      Gate.Wait;
      Seen (Id) := A (2) + 1;
   end Use_1;

   Rounds : constant := 500;
   task type Holder (Id : Positive) is
      entry Start;
   end Holder;
   task body Holder is
   begin
      for R in 1 .. Rounds loop
         accept Start;
         if Id >= 3 then
            Use_2 (E.O.A, E.O.A, Id);
         else
            Use_1 (E.O.A, Id);
         end if;
         Gate.Done;
      end loop;
   end Holder;
   H1 : Holder (1); H2 : Holder (2); H3 : Holder (3); H4 : Holder (4);

   PEs, Once, Bad : Natural := 0;
   procedure Release is
   begin
      E := (I => 1, O => null);
   exception
      when Program_Error => PEs := PEs + 1;
   end Release;
   procedure Release_Holding (A : in out Arr) is
   begin
      Release;
      A (1) := 0;
   end Release_Holding;
   F0 : Natural;
begin
   for R in 1 .. Rounds loop
      E.O := Rec'(others => <>);
      F0 := Fin.Get;
      H1.Start; H2.Start; H3.Start; H4.Start;
      Gate.Wait_All_Pinned;
      if R mod 2 = 1 then
         Release_Holding (E.O.A);
      else
         Release;
      end if;
      Gate.Open;
      Gate.Wait_All_Done;
      if Fin.Get - F0 = 1 and then E.O = null then
         Once := Once + 1;
      else
         Bad := Bad + 1;
         Put_Line ("round" & R'Image & " finalized" & Natural'Image (Fin.Get - F0));
      end if;
   end loop;
   Put_Line ("rounds" & Rounds'Image & " PE" & PEs'Image & " finalized once"
             & Once'Image & " (bad" & Bad'Image & ")");
end Opt_Rt_B_T11;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: rounds 500 PE 500 finalized once 500 (bad 0)
