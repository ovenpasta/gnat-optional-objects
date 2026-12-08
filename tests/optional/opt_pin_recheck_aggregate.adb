--  Fuzz seed 100235 (reduced): in the component assignments of an
--  aggregate, which the expander analyzes with all checks suppressed, the
--  pin of a dereference did not make the access check again. The checks of
--  the name G.T.Left.L are made before the aggregate, NukeF (1) then
--  replaces G.T by G.T.Left (null components), and the component Ov read
--  through a null pointer (valgrind: invalid read at address 8 with the
--  check on). Expected: Constraint_Error (access check failed) raised by the
--  pin, which reads the pointer again.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Pin_Recheck_Aggregate is
   type Leaf is record
      K : Integer := 0;
   end record;
   subtype OLeaf is null or Leaf;
   type Node is record
      L           : OLeaf;
      Left, Right : null or Node;
   end record;
   type Holder is record
      T : null or Node;
   end record;
   type VRec is record
      K  : Integer := 0;
      Ov : OLeaf;
   end record;
   type Arr is array (1 .. 2) of OLeaf;
   G  : null or Holder;
   GR : VRec;
   GA : Arr;
   function NukeF return Integer is
   begin
      if G /= null and then G.T /= null then
         G.T := G.T.Left;
      end if;
      return 1;
   end NukeF;
   procedure Reset is
   begin
      G := Holder'(T => Node'(L => Leaf'(K => 1),
                              Left => Node'(L => null, Left => null,
                                            Right => null),
                              Right => null));
   end Reset;
begin
   Reset;
   begin
      GR := VRec'(K => NukeF, Ov => G.T.Left.L);
      Put_Line ("record: no exception");
   exception
      when E : Constraint_Error => Put_Line ("record: " & Exception_Message (E));
   end;
   Reset;
   begin
      GA := (1 => Leaf'(K => NukeF), 2 => G.T.Left.L);
      Put_Line ("array: no exception");
   exception
      when E : Constraint_Error => Put_Line ("array: " & Exception_Message (E));
   end;
   Reset;
   begin
      GR := (GR with delta K => NukeF + G.T.Left.L.K);
      Put_Line ("delta: no exception");
   exception
      when E : Constraint_Error => Put_Line ("delta: " & Exception_Message (E));
   end;
end Opt_Pin_Recheck_Aggregate;

--  TEST: run -gnatX0
--  VALGRIND-ACCESS
--  MEMCHECK: both the invalid reads matter; leaks are not checked: a
--  component of an aggregate already allocated when another raises is lost
--  OUTPUT: record: opt_pin_recheck_aggregate.adb:48 access check failed
--  OUTPUT: array: opt_pin_recheck_aggregate.adb:55 access check failed
--  OUTPUT: delta: opt_pin_recheck_aggregate.adb:62 access check failed
--  TEST: run -gnatX0 -O2
--  OUTPUT: record: opt_pin_recheck_aggregate.adb:48 access check failed
--  OUTPUT: array: opt_pin_recheck_aggregate.adb:55 access check failed
--  OUTPUT: delta: opt_pin_recheck_aggregate.adb:62 access check failed
