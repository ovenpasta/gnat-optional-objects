--  Fuzzer finding (seed 1075, reduced with reduce.py then by hand).
--  gigi crash: a case expression whose selector reads a component of an
--  optional object and one of whose alternatives builds a controlled
--  temporary. Also with -gnatp.
--  PRE-EXISTING upstream bug of the -gnatX0 mode: stock GNAT 16.1 with
--  -gnatX0 crashes the same way when the selector is an access dereference
--  (crash_trans_8764_pristine_gnatX0_also.adb; no crash without -gnatX0).
--  Optionals require -gnatX0, so every user of the feature can hit it.
--
--  Command:  gcc -c -gnatX0 crash_trans_8764_case_expr_selector.adb
--  Actual:   GNAT BUG DETECTED ... in gnat_to_gnu, at ada/gcc-interface/trans.cc:8764
--  Expected: compiles.

with Ada.Finalization;
procedure Crash_Trans_8764_Case_Expr_Selector is
   type Ctl is new Ada.Finalization.Controlled with null record;
   type Leaf is record
      P : Ctl;
   end record;
   type Vec is array (Positive range <>) of Integer;
   G : null or Vec := Vec'(1, 2, 3);
   X : Integer;
   function F1 (A : Leaf) return Integer is (1);
begin
   X := (case G (1) is
           when 0      => F1 (Leaf'(P => <>)),
           when others => 2);
end Crash_Trans_8764_Case_Expr_Selector;
