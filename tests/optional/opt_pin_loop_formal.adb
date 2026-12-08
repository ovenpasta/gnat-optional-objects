--  Interference check (pins), review3/c/c04.adb (H1): a loop over a part of
--  the value of an optional object whose body releases the object (pinned
--  during the loop), and a formal passed by reference released by the callee
--  (pinned during the call).

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Pin_Loop_Formal is
   type Arr is array (1 .. 64) of Integer;
   type Tree is record
      Data        : Integer := 0;
      V           : Arr := (others => 0);
      Left, Right : null or Tree;
   end record;
   X : null or Tree := Tree'(Data => 1, V => (others => 1), Left => null, Right => null);
   procedure P (A : in out Arr) is
   begin
      X := null;
      A (1) := 5;
   end P;
   procedure Q (A : Arr) is
   begin
      X := Tree'(Data => 2, V => (others => 2), Left => null, Right => null);
      Put_Line ("Q sees" & A (1)'Image);
   end Q;
begin
   begin
      for E of X.V loop
         X := null;
         E := 1;
         exit;
      end loop;
      Put_Line ("loop survived");
   exception
      when E : Program_Error => Put_Line ("loop: " & Exception_Message (E));
   end;
   Put_Line ("X.V (1) =" & X.V (1)'Image);
   X := Tree'(Data => 1, V => (others => 1), Left => null, Right => null);
   begin
      P (X.V);
      Put_Line ("P survived");
   exception
      when E : Program_Error => Put_Line ("P: " & Exception_Message (E));
   end;
   X := Tree'(Data => 1, V => (others => 1), Left => null, Right => null);
   begin
      Q (X.V);
   exception
      when E : Program_Error => Put_Line ("Q: " & Exception_Message (E));
   end;
   Put_Line ("X.Data =" & X.Data'Image);
end Opt_Pin_Loop_Formal;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: loop: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: X.V (1) = 1
--  OUTPUT: P: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: Q: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: X.Data = 1

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: loop: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: X.V (1) = 1
--  OUTPUT: P: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: Q: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: X.Data = 1
