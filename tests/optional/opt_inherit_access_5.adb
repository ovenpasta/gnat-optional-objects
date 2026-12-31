--  Access to an inherited subprogram with null or D is rejected if D has
--  values that its parent type does not have: a call through the access value
--  would not check them.

--  TEST: error -gnatX0 -gnata
--  ERRORS: 2
--  EXPECT: access to inherited subprogram "Show" is not yet supported

procedure Opt_Inherit_Access_5 is
   package P is
      type T is range 1 .. 100;
      procedure Show (X : null or T);
   end P;
   package body P is
      procedure Show (X : null or T) is null;
   end P;
   type W is new P.T'Base;
   type Acc is access procedure (X : null or W);
   Ptr : Acc := Show'Access;
begin
   null;
end Opt_Inherit_Access_5;
