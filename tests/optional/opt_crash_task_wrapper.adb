--  Review 8 item 4: the wrapper of a type declared outside a task body,
--  first needed by an object of the task body, was declared in the task
--  body (which becomes a procedure) while its scope was the enclosing
--  unit, so a later use there crashed gigi (decl.cc:489). It is declared
--  before the body now (review8/b/w/bug/bug2.adb).

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Crash_Task_Wrapper is
   type Rec is record
      A : Integer := 1;
   end record;
   task type W;
   task body W is
      X : null or Rec := Rec'(others => <>);
   begin
      Put_Line ("task" & X.A'Image);
   end W;
   Z : null or Rec;
   protected P is
      procedure Q;
   end P;
   protected body P is
      procedure Q is
         Y : null or Rec := Rec'(A => 2);
      begin
         Put_Line ("protected" & Y.A'Image);
      end Q;
   end P;
begin
   declare
      T : W;
   begin
      null;
   end;
   P.Q;
   Z := Rec'(A => 3);
   Put_Line ("main" & Z.A'Image);
end Opt_Crash_Task_Wrapper;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: task 1
--  OUTPUT: protected 2
--  OUTPUT: main 3
