--  Interference check (pins), review7 A3: the index of an abort statement,
--  of a requeue statement and of an accept statement, and the family of an
--  entry of a task type, computed by a call with a by-reference actual that
--  is a part of an optional object: the index or bound is captured in a
--  constant declaration, which is the region. The callee releases the
--  owner: Program_Error.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Task_Index is
   type Rec is record
      S : String (1 .. 4) := "abcd";
   end record;
   X : null or Rec;

   function F (S : String) return Integer is
   begin
      X := null;
      return S'Length - 3;
   end F;

   procedure Reset is
   begin
      X := (S => "abcd");
   end Reset;

   task TA is
      entry Fam (1 .. 2);
      entry Go;
      entry Done;
   end TA;
   task body TA is
   begin
      accept Go;
      Reset;
      begin
         accept Fam (F (X.S));
      exception
         when Program_Error => Put_Line ("accept PE ok");
      end;
      accept Done;
   end TA;

   protected P is
      entry E (Ok : out Boolean);
      entry R (1 .. 2) (Ok : out Boolean);
   end P;
   protected body P is
      entry E (Ok : out Boolean) when True is
      begin
         Reset;
         requeue R (F (X.S));
      end E;
      entry R (for I in 1 .. 2) (Ok : out Boolean) when True is
      begin
         Ok := True;
      end R;
   end P;

   task type Idle;
   task body Idle is
   begin
      null;
   end Idle;
   type Idle_Arr is array (1 .. 2) of Idle;

   Ok : Boolean;
begin
   Reset;
   begin
      declare
         task type TT is
            entry E (1 .. F (X.S));
         end TT;
         task body TT is
         begin
            null;
         end TT;
         T : TT;
      begin
         null;
      end;
      Put_Line ("1 no exception");
   exception
      when Program_Error => Put_Line ("1 PE ok");
   end;

   TA.Go;
   TA.Done;

   begin
      P.E (Ok);
      Put_Line ("2 no exception");
   exception
      when Program_Error => Put_Line ("2 PE ok");
   end;

   declare
      Tasks : Idle_Arr;
   begin
      Reset;
      abort Tasks (F (X.S));
      Put_Line ("3 no exception");
   exception
      when Program_Error => Put_Line ("3 PE ok");
   end;
end Opt_Pin_Task_Index;

--  TEST: run -gnatX0
--  SKIP-WITH: -gnatp the program waits for the Program_Error of the interference check, which -gnatp suppresses
--  VALGRIND-TASKING
--  OUTPUT: 1 PE ok
--  OUTPUT: accept PE ok
--  OUTPUT: 2 PE ok
--  OUTPUT: 3 PE ok

--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT: rejected: 0
