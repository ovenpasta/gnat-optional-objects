--  An inherited subprogram is overridden also by one whose profile differs
--  only by the null inclusion or exclusion, since T, not null T and null or T
--  are subtypes of one type; the overriding indicators must agree with it

procedure Opt_Derive_Over_Reject is
   package Pk is
      type T is null or range 1 .. 100;
      procedure Q (X : not null T) is null;
      function F return T is (null);
   end Pk;

   package Ov is
      type D is new Pk.T;
      overriding procedure Q (X : D) is null;       --  overrides
      not overriding function F return not null D is (1);
      overriding procedure R2 (X : D) is null;
   end Ov;

begin
   null;
end Opt_Derive_Over_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_derive_over_reject.adb:12:04: error: missing body for "Ov"
--  EXPECT: opt_derive_over_reject.adb:15:22: error: subprogram "F" overrides inherited operation at line 13
--  EXPECT: opt_derive_over_reject.adb:15:22: error: subprogram "F" overrides inherited operation
--  EXPECT: opt_derive_over_reject.adb:16:18: error: subprogram "R2" is not overriding
--  ERRORS: 4
