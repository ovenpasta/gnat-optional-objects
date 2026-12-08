--  Interference check (pins), review6/corpus/repro/r02_pred_inout.adb: the
--  expander uses the name of an actual again after the call (predicate and
--  invariant checks of in out parameters, copy back with range check,
--  validity checks, postconditions with 'Old, contract cases), sometimes by
--  sharing the subtree of the name (Relocate_Node). The pinned dereference
--  of such a name is evaluated once, before the call, and read by both (it
--  used to be duplicated, and gigi crashed in save_gnu_tree). The callees
--  release X: Program_Error for a part passed by reference, Constraint_Error
--  for the copy back of a part passed by copy (the name is evaluated again
--  after the call, and the object is null), no invalid access.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Opt_Pin_Dup_P; use Opt_Pin_Dup_P;
procedure Opt_Pin_Actual_Copies is
   type Interval is record
      Lo, Hi : Integer;
   end record
     with Dynamic_Predicate => Interval.Lo <= Interval.Hi;
   type Local_Node is record
      Span : Interval;
      Next : null or Local_Node;
   end record;
   procedure Widen (I : in out Interval) is
   begin
      I.Hi := I.Hi + 1;
   end Widen;
   S : null or Local_Node;
begin
   S := Local_Node'((1, 2), null);
   Widen (S.Span);
   Put_Line ("r02:" & S.Span.Hi'Image);
   S := null;

   for K in 1 .. 6 loop
      X := (others => <>);
      begin
         case K is
            when 1 => Opt_Pin_Dup_P.Widen (X.Span);
            when 2 => Bump (X.Cnt);
            when 3 => Set (X.S);
            when 4 => Twice (X.E);
            when 5 => Inc (X.F);
            when others => Inc_Cases (X.F);
         end case;
         Put_Line (K'Image & " no exception");
      exception
         when E : others => Put_Line (K'Image & " " & Exception_Name (E));
      end;
   end loop;
   X := null;
end Opt_Pin_Actual_Copies;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_pin_dup_p.ads support/opt_pin_dup_p.adb
--  VALGRIND
--  OUTPUT: r02: 3
--  OUTPUT:  1 PROGRAM_ERROR
--  OUTPUT:  2 PROGRAM_ERROR
--  OUTPUT:  3 CONSTRAINT_ERROR
--  OUTPUT:  4 PROGRAM_ERROR
--  OUTPUT:  5 CONSTRAINT_ERROR
--  OUTPUT:  6 CONSTRAINT_ERROR

--  TEST: run -gnatX0 -gnata -gnatVa -O2
--  WITH: support/opt_pin_dup_p.ads support/opt_pin_dup_p.adb
--  VALGRIND
--  OUTPUT: r02: 3
--  OUTPUT:  1 PROGRAM_ERROR
--  OUTPUT:  2 PROGRAM_ERROR
--  OUTPUT:  3 CONSTRAINT_ERROR
--  OUTPUT:  4 PROGRAM_ERROR
--  OUTPUT:  5 CONSTRAINT_ERROR
--  OUTPUT:  6 CONSTRAINT_ERROR

--  TEST: run -gnatX0 -gnata -gnatVa
--  WITH: support/opt_pin_dup_p.ads support/opt_pin_dup_p.adb
--  VALGRIND
--  OUTPUT: r02: 3
--  OUTPUT:  1 PROGRAM_ERROR
--  OUTPUT:  2 PROGRAM_ERROR
--  OUTPUT:  3 CONSTRAINT_ERROR
--  OUTPUT:  4 PROGRAM_ERROR
--  OUTPUT:  5 CONSTRAINT_ERROR
--  OUTPUT:  6 CONSTRAINT_ERROR
