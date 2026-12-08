--  FALSE POSITIVE: assignment X := <record aggregate> where the aggregate
--  has a box (<>, default-initialized) for an OPTIONAL component and
--  another component reads through X (X.Left, or even just the scalar
--  X.V). Program_Error "optional object is in use" with the check on;
--  fine with -gnatp. With "=> null" instead of "=> <>", or through a
--  temporary, or a box only on a non-optional component: no error.
--  Cause (-gnatG): with a box the aggregate is built in place in a new
--  block (P := new Node; P.all.v := ...; P.all.left := <X.Left pinned>;
--  NodeNIIP (P.all.right)). The pin taken for reading X's block (G..b) is
--  released only in the finalizer of the block that also contains the
--  store "x._p := ..." and its check_release (x._p) -> raise_in_use.
--  The read is complete (value copied/adjusted) before the store; no
--  reference into X's old block survives: not interference.
--  gnatmake -q -f -gnatX0 -g a_agg_box.adb && ./a_agg_box
--  Actual (check on):  1 PE, 2 PE, 3 PE, 4 PE, 5 ok, 6 ok, 7 ok
--  Expected (= -gnatp): all ok
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fp_Agg_Box is
   type Node is record
      V           : Integer;
      Left, Right : null or Node;
   end record;
   X : null or Node;
   procedure T (Id : Positive) is
   begin
      X := Node'(1, Node'(2, null, null), null);
      case Id is
         when 1 => X := Node'(V => 3, Left => X.Left, Right => <>);
         when 2 => X := Node'(V => 3, Left => X.Left, others => <>);
         when 3 => X := Node'(V => X.V, Left | Right => <>);   --  reset children
         when 4 => X := Node'(V => 3, Left => <>, Right => X.Left);
         when 5 => X := Node'(V => 3, Left => X.Left, others => null);
         when 6 => X := (X with delta V => 3);
         when 7 => declare
                      Y : constant null or Node :=
                        Node'(V => 3, Left => X.Left, Right => <>);
                   begin
                      X := Y;
                   end;
         when others => null;
      end case;
      Put_Line (Id'Image & " ok");
   exception
      when Program_Error => Put_Line (Id'Image & " PE");
   end T;
begin
   for I in 1 .. 7 loop
      T (I);
   end loop;
end Opt_Pin_Fp_Agg_Box;

--  Review7 item 12 (false positives): expected results after the fix; case 4
--  of call_actual_pin (a composite result) still pins (see the report).

--  TEST: run -gnatX0
--  VALGRIND
--  MEMCHECK: both aggregate with <> for an optional component (uninitialised reads)
--  OUTPUT:  1 ok
--  OUTPUT:  2 ok
--  OUTPUT:  3 ok
--  OUTPUT:  4 ok
--  OUTPUT:  5 ok
--  OUTPUT:  6 ok
--  OUTPUT:  7 ok

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  MEMCHECK: both aggregate with <> for an optional component (uninitialised reads)
--  OUTPUT:  1 ok
--  OUTPUT:  2 ok
--  OUTPUT:  3 ok
--  OUTPUT:  4 ok
--  OUTPUT:  5 ok
--  OUTPUT:  6 ok
--  OUTPUT:  7 ok
