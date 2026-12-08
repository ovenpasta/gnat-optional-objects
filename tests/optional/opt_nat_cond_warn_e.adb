--  Review 4, item 6 (review4/s/e03.adb): no warning, hence no error with
--  -gnatwe, for X := (if C then X else null). See opt_nat_cond_warn.adb.

procedure Opt_Nat_Cond_Warn_E (C : Boolean; R : out Boolean) is
   type Node is record
      D    : Integer := 0;
      Left : null or Node;
   end record;
   X : null or Node;
begin
   X := (if C then X else null);
   X := (if C then (if not C then null else X) else Node'(D => 1, Left => X));
   R := X = null;
end Opt_Nat_Cond_Warn_E;

--  TEST: compile -gnatX0 -gnatwa -gnatwe
