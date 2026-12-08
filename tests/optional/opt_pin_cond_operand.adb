--  Interference check (pins), review 8 finding 1 (blocker): the condition
--  of an if expression or the selector of a case expression that reads a
--  part of an optional object, as an operand next to a call that releases
--  or replaces the object (a call whose result is captured before the
--  statement, or the other operand of an operator, evaluated in an
--  arbitrary order). The access, index and discriminant checks of the read
--  are actions made before the statement, so the call may come between
--  them and the read: the read must be pinned (and its checks after the
--  pin), never "elided as sequenced" (formerly a heap-buffer-overflow, a
--  null dereference, or a silent read of unrelated memory). The last cases
--  are controls without interference (the read is complete before the
--  call): no Program_Error.

with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO;    use Ada.Text_IO;
with Opt_Pin_Cop_P;  use Opt_Pin_Cop_P;

procedure Opt_Pin_Cond_Operand is
   J : Integer := 30;

   procedure Try (Id : Integer; Mode : Integer) is
      V : Integer := -1;
   begin
      Reset;
      MMode := Mode;

      case Id is
         when 1 => V := (if Y.A (J) = 5 then 0 else 1) + Make.I;
         when 2 => V := (if Y.A (J) = 5 then 2 else 3) * Make.I;
         when 3 => V := Integer'Max ((if Y.A (J) = 5 then 0 else 1), Make.I);
         when 4 =>
            if (if Y.A (J) = 5 then True else False) and Make.I = 1 then
               V := 1;
            end if;
         when 5 => V := (if Y.C.K = 7 then 0 else 1) + Make.I;
         when 6 =>
            V := (if Y.A (J) = 5 then 0 else 1)
                   + (if Make.I = 1 then 1 else 0);
         when 7 => V := (case Y.A (J) is when 5 => 1, when others => 2)
                          + Make.I;
         when 8 =>
            V := (if Y.A (J) = 5 then 0 else 1)
                   + Character'Pos (Nuke_Str (2));
         when 9 =>
            V := (case Y.C.K is when 7 => 1, when others => 0)
                   + Character'Pos (Nuke_Str (2));
         when 10 =>
            declare
               W : constant Integer :=
                 (if Y.A (J) = 5 then 0 else 1)
                   + Character'Pos (Nuke_Str (2));
            begin
               V := W;
            end;
         when 11 =>
            Y.A (J) := (if Y.A (J) = 5 then 1 else 2)
                         + Character'Pos (Nuke_Str (2));
            V := 0;
         when 12 => V := (if Y.A (J) = 5 then 0 else 1) + Nuke_Rec.I;
         when 13 => V := (if Y.A (J) = 5 then 0 else 1) + Nuke_Int;

         --  Controls: the read is complete before the call

         when 14 => V := Boolean'Pos (Y.A (J) = 5 and then Make.I = 1);
         when 15 =>
            if Y.A (J) = 5 and then Nuke_Int = 1 then
               V := 1;
            end if;
         when others =>
            V := (case Y.A (J) is when 5 => Nuke_Int, when others => 0);
      end case;

      Put_Line (Id'Image & Mode'Image & ": V =" & V'Image);
   exception
      when E : Program_Error =>
         Put_Line (Id'Image & Mode'Image & ": PE " & Exception_Message (E));
      when E : Constraint_Error =>
         Put_Line (Id'Image & Mode'Image & ": CE " & Exception_Message (E));
   end Try;

begin
   for Id in 1 .. 16 loop
      for Mode in 0 .. 1 loop
         Try (Id, Mode);
      end loop;
   end loop;

   Y := null;
end Opt_Pin_Cond_Operand;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_cop_p.ads support/opt_pin_cop_p.adb
--  VALGRIND
--  OUTPUT:  1 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  1 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  5 0: CE opt_pin_cond_operand.adb:35 access check failed
--  OUTPUT:  5 1: CE opt_pin_cond_operand.adb:35 access check failed
--  OUTPUT:  6 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  6 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  8 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  8 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  9 0: CE opt_pin_cond_operand.adb:45 access check failed
--  OUTPUT:  9 1: CE opt_pin_cond_operand.adb:45 access check failed
--  OUTPUT:  10 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  10 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  11 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  11 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  12 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  12 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  13 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  13 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  14 0: V = 1
--  OUTPUT:  14 1: V = 1
--  OUTPUT:  15 0: V = 1
--  OUTPUT:  15 1: V = 1
--  OUTPUT:  16 0: V = 1
--  OUTPUT:  16 1: V = 1

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_cop_p.ads support/opt_pin_cop_p.adb
--  VALGRIND
--  OUTPUT:  1 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  1 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  5 0: CE opt_pin_cond_operand.adb:35 access check failed
--  OUTPUT:  5 1: CE opt_pin_cond_operand.adb:35 access check failed
--  OUTPUT:  6 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  6 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  8 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  8 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  9 0: CE opt_pin_cond_operand.adb:45 access check failed
--  OUTPUT:  9 1: CE opt_pin_cond_operand.adb:45 access check failed
--  OUTPUT:  10 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  10 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  11 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  11 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  12 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  12 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  13 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  13 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  14 0: V = 1
--  OUTPUT:  14 1: V = 1
--  OUTPUT:  15 0: V = 1
--  OUTPUT:  15 1: V = 1
--  OUTPUT:  16 0: V = 1
--  OUTPUT:  16 1: V = 1

--  (review 9: legality and the outcome must not depend on -gnatVa, which
--  captures the operands of "and" for their validity checks)
--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_pin_cop_p.ads support/opt_pin_cop_p.adb
--  VALGRIND
--  OUTPUT:  1 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  1 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  5 0: CE opt_pin_cond_operand.adb:35 access check failed
--  OUTPUT:  5 1: CE opt_pin_cond_operand.adb:35 access check failed
--  OUTPUT:  6 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  6 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  8 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  8 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  9 0: CE opt_pin_cond_operand.adb:45 access check failed
--  OUTPUT:  9 1: CE opt_pin_cond_operand.adb:45 access check failed
--  OUTPUT:  10 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  10 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  11 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  11 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  12 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  12 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  13 0: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  13 1: PE System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  14 0: V = 1
--  OUTPUT:  14 1: V = 1
--  OUTPUT:  15 0: V = 1
--  OUTPUT:  15 1: V = 1
--  OUTPUT:  16 0: V = 1
--  OUTPUT:  16 1: V = 1
