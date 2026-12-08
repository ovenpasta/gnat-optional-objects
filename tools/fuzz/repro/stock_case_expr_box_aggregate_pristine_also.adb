--  Control (fuzz campaign of review 9, seeds 909, 944, 1001): stock GNAT
--  16.1 with -gnatX0 (all extensions), no optional object: an aggregate
--  with a box for an access component, in an alternative of a case
--  expression, crashes gigi:
--  gcc -Bgcc/pristine/ -c -gnatX0 stock_case_expr_box_aggregate_pristine_also.adb
--  -> GNAT BUG DETECTED ... in gnat_to_gnu, at ada/gcc-interface/trans.cc:8764
--  (the aggregate is not expanded). Compiles with -gnat2022. The same with
--  "L : null or Leaf" (fuzzer programs). Pre-existing upstream bug.
procedure Stock_Case_Expr_Box_Aggregate_Pristine_Also is
   type Leaf is record
      K : Integer := 0;
   end record;
   type Holder is record
      Cnt : Integer := 0;
      L   : access Leaf;
   end record;
   function F1 (A1 : Holder) return Integer is (A1.Cnt);
   K : Integer := 3;
   R : Integer;
begin
   R := (case K mod 3 is when 0 => F1 (Holder'(others => <>)),
                         when others => 17);
end Stock_Case_Expr_Box_Aggregate_Pristine_Also;
--  The same with a controlled component instead of the access component.
--  The error may be reported at a wrong line (seed 909: at a subtype
--  declaration).
