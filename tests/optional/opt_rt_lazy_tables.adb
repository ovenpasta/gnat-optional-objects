--  Run time of the interference check (review7 B5): in the shared mode, a
--  task keeps its pin table after its last unpin (idle), takes it again at
--  its next pin, and idle tables are taken back by the release checks of
--  the tasks (marked by one, freed by the next) or reused by other tasks.
--  Here, tasks pin and unpin their own objects again and again and release
--  objects (so their tables go through all the states, concurrently with
--  the release checks of the others), while a holder and a checker do
--  synchronized rounds: the holder pins G and lets the checker try to
--  replace it (Program_Error expected every time), then unpins it and lets
--  the checker replace it (no exception expected every time). Afterwards,
--  two release checks of the environment task take the idle tables back:
--  Pins_In_Use is zero.

with Ada.Text_IO;          use Ada.Text_IO;
with System.Optional_Pins; use System.Optional_Pins;

procedure Opt_Rt_Lazy_Tables is

   type Arr is array (1 .. 4) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;

   Rounds  : constant := 300;
   Toggles : constant := 20_000;
   --  Each toggler makes at least Toggles iterations, and goes on until
   --  the checker is done

   Done : Boolean := False;
   pragma Atomic (Done);

   G : null or Rec := Rec'(others => <>);
   --  Declared before the task type Toggler (with the compiler installed in
   --  December 2026, an optional object declared after a task body that
   --  declares one crashes gigi, decl.cc:489)

   procedure Touch (A : in out Arr) with No_Inline;
   procedure Touch (A : in out Arr) is
   begin
      A (1) := A (1) + 1;
   end Touch;

   task type Toggler;
   task body Toggler is
      X, Y : null or Rec := Rec'(others => <>);
      I    : Natural := 0;
   begin
      while I < Toggles or else not Done loop
         I := I + 1;
         Touch (X.A);   --  pin and unpin X

         if I mod 64 = 0 then
            Y := null;   --  a release check (Pins_In_Use is not zero)
            Y := Rec'(others => <>);
            delay 0.0;   --  let the holder and the checker run (valgrind)
         end if;
      end loop;
   end Toggler;

   protected Sync is
      procedure Pinned;
      entry Wait_Pinned;
      procedure Tried;
      entry Wait_Tried;
      procedure Unpinned;
      entry Wait_Unpinned;
      procedure Replaced;
      entry Wait_Replaced;
   private
      P, T, U, R : Boolean := False;
   end Sync;

   protected body Sync is
      procedure Pinned is
      begin
         P := True;
      end Pinned;

      entry Wait_Pinned when P is
      begin
         P := False;
      end Wait_Pinned;

      procedure Tried is
      begin
         T := True;
      end Tried;

      entry Wait_Tried when T is
      begin
         T := False;
      end Wait_Tried;

      procedure Unpinned is
      begin
         U := True;
      end Unpinned;

      entry Wait_Unpinned when U is
      begin
         U := False;
      end Wait_Unpinned;

      procedure Replaced is
      begin
         R := True;
      end Replaced;

      entry Wait_Replaced when R is
      begin
         R := False;
      end Wait_Replaced;
   end Sync;

   Missed   : Natural := 0;
   Spurious : Natural := 0;

   procedure Hold (A : in out Arr) is
   begin
      Sync.Pinned;
      Sync.Wait_Tried;
      A (2) := A (2) + 1;
   end Hold;

   task Holder;
   task body Holder is
   begin
      for I in 1 .. Rounds loop
         Hold (G.A);         --  pins G during the call
         Sync.Unpinned;
         Sync.Wait_Replaced;
      end loop;
   end Holder;

   task Checker;
   task body Checker is
   begin
      for I in 1 .. Rounds loop
         Sync.Wait_Pinned;

         begin
            G := Rec'(others => <>);
            Missed := Missed + 1;
         exception
            when Program_Error =>
               null;
         end;

         Sync.Tried;
         Sync.Wait_Unpinned;

         begin
            G := Rec'(others => <>);
         exception
            when Program_Error =>
               Spurious := Spurious + 1;
         end;

         Sync.Replaced;
      end loop;

      Done := True;
   end Checker;

   N : null or Rec;

begin
   declare
      Togglers : array (1 .. 4) of Toggler;
   begin
      null;
   end;

   --  The togglers are done, so is the checker; wait for the holder

   while not Holder'Terminated loop
      delay 0.01;
   end loop;

   Put_Line ("missed:" & Missed'Image & ", spurious:" & Spurious'Image);

   N := Rec'(others => <>);
   N := null;
   N := Rec'(others => <>);
   N := null;
   Put_Line ("pins in use:" & Pins_In_Use'Image);
end Opt_Rt_Lazy_Tables;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: missed: 0, spurious: 0
--  OUTPUT: pins in use: 0

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: missed: 0, spurious: 0
--  OUTPUT: pins in use: 0
