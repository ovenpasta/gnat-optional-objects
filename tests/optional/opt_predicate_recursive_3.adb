--  The predicate of type R converts another object of type R to null or R.

--  TEST: error -gnatX0 -gnata
--  ERRORS: 2
--  EXPECT: value of type "R" cannot be converted to an optional object in its own predicate
--  EXPECT: use an explicit subtype of "R" to carry the predicate

procedure Opt_Predicate_Recursive_3 is
   package P is
      type R;
      type AR is access R;
      type R is record
         N : AR;
         A : Integer := 1;
      end record
        with Dynamic_Predicate => R.N = null or else Ok (R.N.all);
      function Ok (X : null or R) return Boolean is
        (X = null or else X.A > 0);
   end P;
begin
   null;
end Opt_Predicate_Recursive_3;
