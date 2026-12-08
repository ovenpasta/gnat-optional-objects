--  Interference check (pins) across tasks (review6 item 12): a task aborted
--  while it holds pins (a by-reference actual that is a part of a shared
--  optional object, pinned during the call) removes them in its cleanups;
--  so does the abortable part of an asynchronous select. Before the abort,
--  a release by another task raises Program_Error; after it, the release
--  succeeds.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Tasks_Abort is
   type Arr is array (1 .. 64) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   X : null or Rec;

   protected Flag is
      procedure Set;
      entry Wait;
      procedure Reset;
   private
      Is_Set : Boolean := False;
   end Flag;
   protected body Flag is
      procedure Set is
      begin
         Is_Set := True;
      end Set;
      entry Wait when Is_Set is
      begin
         null;
      end Wait;
      procedure Reset is
      begin
         Is_Set := False;
      end Reset;
   end Flag;

   procedure Hold (A : in out Arr) is
   begin
      Flag.Set;
      loop
         A (2) := A (2) + 1;
         delay 0.001;
      end loop;
   end Hold;

   procedure Try_Release (Label : String) is
   begin
      X := null;
      Put_Line (Label & ": released");
   exception
      when Program_Error => Put_Line (Label & ": Program_Error");
   end Try_Release;

   task type Holder is
      entry Start;
   end Holder;
   task body Holder is
   begin
      accept Start;
      Hold (X.A);
   end Holder;

begin
   --  Abort of a task

   X := (A => (others => 1));
   declare
      H : Holder;
   begin
      H.Start;
      Flag.Wait;
      Try_Release ("task holding");
      abort H;
      while not H'Terminated loop
         delay 0.001;
      end loop;
      Try_Release ("task aborted");
   end;

   --  Abortable part of an asynchronous select

   Flag.Reset;
   X := (A => (others => 1));
   select
      delay 0.05;
   then abort
      Hold (X.A);
   end select;
   Try_Release ("abortable part aborted");
end Opt_Pin_Tasks_Abort;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: task holding: Program_Error
--  OUTPUT: task aborted: released
--  OUTPUT: abortable part aborted: released

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: task holding: Program_Error
--  OUTPUT: task aborted: released
--  OUTPUT: abortable part aborted: released
