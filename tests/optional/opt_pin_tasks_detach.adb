--  Interference check (pins) across tasks (review6 item 12): an implicit
--  release of a pinned block (the assignment of a record extension that
--  owns the optional object, whose finalization detaches the block) in a
--  task, while another task holds a pin on it (a by-reference actual of an
--  entry call): Program_Error in the task that releases (handled there),
--  the owner is null, the detached block stays valid for the reference of
--  the caller and is finalized and freed by the task that removes its last
--  pin (the caller). The same in one task.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Opt_Pin_Tasks_Detach is
   Finalized : Natural := 0;
   pragma Atomic (Finalized);

   type Ctl is new Ada.Finalization.Controlled with null record;
   overriding procedure Finalize (C : in out Ctl);
   overriding procedure Finalize (C : in out Ctl) is
   begin
      Finalized := Finalized + 1;
   end Finalize;

   type Arr is array (1 .. 64) of Integer;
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

   procedure Release_E (Who : String) is
   begin
      E := (I => 2, O => null);
      Put_Line (Who & ": released");
   exception
      when Program_Error => Put_Line (Who & ": Program_Error");
   end Release_E;

   procedure Local (A : in out Arr) is
   begin
      Release_E ("same task");
      A (2) := 3;   --  the detached block is still valid
   end Local;

   task T is
      entry Use_It (A : in out Arr);
   end T;
   task body T is
   begin
      accept Use_It (A : in out Arr) do
         Release_E ("other task");
         A (2) := 4;   --  the caller's pin keeps the block
      end Use_It;
   end T;

begin
   E.O := Rec'(others => <>);
   Finalized := 0;
   Local (E.O.A);
   Put_Line ("same task: owner " & (if E.O = null then "null" else "set")
             & ", finalized" & Finalized'Image);

   E.O := Rec'(others => <>);
   Finalized := 0;
   T.Use_It (E.O.A);
   Put_Line ("other task: owner " & (if E.O = null then "null" else "set")
             & ", finalized" & Finalized'Image);
end Opt_Pin_Tasks_Detach;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: same task: Program_Error
--  OUTPUT: same task: owner null, finalized 1
--  OUTPUT: other task: Program_Error
--  OUTPUT: other task: owner null, finalized 1

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: same task: Program_Error
--  OUTPUT: same task: owner null, finalized 1
--  OUTPUT: other task: Program_Error
--  OUTPUT: other task: owner null, finalized 1
