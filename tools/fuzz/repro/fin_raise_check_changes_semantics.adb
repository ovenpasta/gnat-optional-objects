--  Fuzzer finding (seed 3454, a "no-nuke" program; reduced with reduce.py,
--  then by hand). OUTPUT DIFFERS between the check on and the check
--  suppressed, in a program without interference: when the Finalize of a
--  temporary of the right-hand side (here the copy made by the delta
--  aggregate) raises, with the check ON the exception is reported inside
--  the generated code (line of type Leaf) and the assignment is NOT done;
--  with the check suppressed (or -gnatp) Program_Error is raised at the
--  statement and the assignment IS done. Valgrind clean in both builds.
--
--  Commands:
--    gnatmake -q -f -gnatX0 -g fin_raise_check_changes_semantics.adb -o on && ./on
--    echo 'pragma Suppress (Interference_Check);' > sup.adc
--    gnatmake -q -f -gnatX0 -g -gnatec=sup.adc fin_raise_check_changes_semantics.adb -o off && ./off
--  Actual (check on):   PE fin_raise_check_changes_semantics.adb:43 finalize/adjust raised exception
--                       (. 1.)
--  Check suppressed:    PE fin_raise_check_changes_semantics.adb:65 finalize/adjust raised exception
--                       (. 1(. 5.))
--  Expected: same output with and without the check. RM 7.6.1 lets the
--  Program_Error be raised after the statement; the check (a pin region or
--  transient scope around the right-hand side?) moves the finalization of
--  the temporary before the assignment. Severity: low (needs a raising
--  Finalize, which is a bounded error), but it is a semantic difference
--  introduced by the check. Not in the known-not-done list.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Finalization;
procedure Fin_Raise_Check_Changes_Semantics is
   package Pay is
      Fail : Boolean := False;
      Boom : exception;
      type Ctl is new Ada.Finalization.Controlled with null record;
      overriding procedure Finalize (C : in out Ctl);
   end Pay;
   package body Pay is
      procedure Finalize (C : in out Ctl) is
      begin
         if Fail then
            Fail := False;
            raise Boom;
         end if;
      end Finalize;
   end Pay;
   type Leaf is record
      K : Integer := 0;
      P : Pay.Ctl;
   end record;
   type Node is record
      K           : Integer := 0;
      L           : null or Leaf;
      Left, Right : null or Node;
   end record;
   subtype Tree is null or Node;
   type Holder is record
      T : Tree;
   end record;
   GH : Holder;
   LN : Node;
   function Img (T : Tree) return String is
     (if T = null then "." else "(" & Img (T.Left) & T.K'Image & Img (T.Right) & ")");
begin
   GH.T := Node'(K => 1, others => <>);
   LN := Node'(K => 2, L => null, Left => Node'(K => 3, L => Leaf'(K => 4, P => <>), others => <>), Right => null);
   begin
      Pay.Fail := True;
      GH.T.Right := Node'(K => 5, L => (Leaf'(LN.Left.L) with delta K => 6),
                          Left => null, Right => null);
   exception
      when E : Program_Error => Put_Line ("PE " & Exception_Message (E));
   end;
   Put_Line (Img (GH.T));
end Fin_Raise_Check_Changes_Semantics;
