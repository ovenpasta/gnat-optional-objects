--  The predicate of a scalar type D calls a function with a parameter null or
--  D, whose value would need a check of the same predicate.

--  TEST: error -gnatX0 -gnata
--  ERRORS: 2
--  EXPECT: current instance of type "D" cannot be converted to an optional object
--  EXPECT: use an explicit subtype of "D" to carry the predicate

procedure Opt_Predicate_Recursive_2 is
   package Q is
      type D is range 1 .. 100
        with Dynamic_Predicate => Ok (D);
      function Ok (X : null or D) return Boolean;
   end Q;
   package body Q is
      function Ok (X : null or D) return Boolean is
        (X = null or else D'(X) < 10);
   end Q;
begin
   null;
end Opt_Predicate_Recursive_2;
