--  Interference check (pins), review7 A1: the statements of an exception
--  handler with a choice parameter (whose scope is internal to the
--  handler) get a region: the callee releases the owner of its by-reference
--  actual, Program_Error. Also in a task body, an accept statement and a
--  nested package body.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Pin_Handler_Choice is
   type Rec is record
      S : String (1 .. 64) := (others => 'a');
   end record;
   X : null or Rec;

   function F (S : String) return Integer is
   begin
      X := null;
      return Character'Pos (S (S'First));
   end F;

   procedure Reset is
   begin
      X := (S => (others => 'a'));
   end Reset;

   procedure In_Handler (N : Positive) is
   begin
      Reset;
      raise Tasking_Error;
   exception
      when E : Tasking_Error =>
         case N is
            when 1 => Put_Line (F (X.S)'Image);
            when others =>
               if F (X.S) > 0 then
                  Put_Line ("read " & Exception_Name (E));
               end if;
         end case;
   end In_Handler;

   task T is
      entry Go;
   end T;

   task body T is
   begin
      accept Go do
         begin
            Reset;
            raise Constraint_Error;
         exception
            when E : Constraint_Error =>
               Put_Line (F (X.S)'Image & Exception_Name (E));
         end;
      exception
         when Program_Error => Put_Line ("accept PE ok");
      end Go;
   end T;

   package P is
      procedure Dummy;
   end P;

   package body P is
      procedure Dummy is null;
   begin
      Reset;
      raise Tasking_Error;
   exception
      when E : others =>
         begin
            Put_Line (F (X.S)'Image);
         exception
            when Program_Error => Put_Line ("package PE ok");
         end;
   end P;

begin
   for N in 1 .. 2 loop
      begin
         In_Handler (N);
      exception
         when Program_Error =>
            Put_Line (N'Image & " PE ok, X kept: "
                      & Boolean'Image (X /= null));
      end;
   end loop;
   T.Go;
end Opt_Pin_Handler_Choice;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: package PE ok
--  OUTPUT:  1 PE ok, X kept: TRUE
--  OUTPUT:  2 PE ok, X kept: TRUE
--  OUTPUT: accept PE ok

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: package PE ok
--  OUTPUT:  1 PE ok, X kept: TRUE
--  OUTPUT:  2 PE ok, X kept: TRUE
--  OUTPUT: accept PE ok

--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT: rejected: 0
