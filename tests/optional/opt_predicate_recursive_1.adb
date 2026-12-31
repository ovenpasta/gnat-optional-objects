--  The predicate of a composite type D calls a function with a parameter null
--  or D, whose value would need a check of the same predicate.

--  TEST: error -gnatX0 -gnata
--  ERRORS: 2
--  EXPECT: current instance of type "D" cannot be converted to an optional object
--  EXPECT: use an explicit subtype of "D" to carry the predicate

procedure Opt_Predicate_Recursive_1 is
   package Q is
      type D is record
         K : Integer := 1;
      end record
        with Dynamic_Predicate => Ok (D);
      function Ok (X : null or D) return Boolean;
   end Q;
   package body Q is
      function Ok (X : null or D) return Boolean is
        (X = null or else X.K < 10);
   end Q;
begin
   null;
end Opt_Predicate_Recursive_1;
