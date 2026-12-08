--  Fuzzer finding (seed 22 of the first sweep), deterministic form.
--  The constant of a declare expression of an optional type, used inside an
--  aggregate that is an actual parameter, is finalized (released) after its
--  stack slot went out of scope.
--
--  Commands: gnatmake -q -f -gnatX0 -g -O0 -fsanitize=address asan_declare_expr_const_in_aggregate.adb -largs -fsanitize=address
--            ./asan_declare_expr_const_in_aggregate
--  Actual:    5
--            ==N==ERROR: AddressSanitizer: stack-use-after-scope ... READ of size 8
--              #0 in asan_declare_expr_const_in_aggregate__leafNIF (generated release of the wrapper)
--  Expected: " 5", no ASan report.
--  Also with -gnatp. Valgrind does not see this small case (the dead slot
--  still holds the right pointer); declare_expr_const_invalid_free_o2.adb
--  shows the consequence (invalid free at -O2).
--  Pre-existing root cause: stock GNAT 16.1 gives the same ASan report for a
--  controlled constant (asan_declare_expr_const_in_aggregate_pristine_also.adb).

with Ada.Text_IO; use Ada.Text_IO;
procedure Asan_Declare_Expr_Const_In_Aggregate is
   type Leaf is record
      K : Integer := 0;
      S : String (1 .. 4) := "leaf";
   end record;
   subtype OLeaf is null or Leaf;
   type Arr is array (1 .. 3) of OLeaf;
   type Holder is record
      Cnt   : Integer := 0;
      Items : Arr;
   end record;
   GH : Holder;
   function Leaf_K (L : OLeaf) return Integer is
     (if L = null then -1 else L.K);
   procedure P1 (H : Holder) is
   begin
      Put_Line (H.Cnt'Image);
   end P1;
begin
   GH.Items (2) := Leaf'(K => 5, S => "abcd");
   P1 (Holder'(Cnt => (declare C : constant OLeaf := GH.Items (2); begin Leaf_K (C)),
               Items => (others => null)));
end Asan_Declare_Expr_Const_In_Aggregate;
