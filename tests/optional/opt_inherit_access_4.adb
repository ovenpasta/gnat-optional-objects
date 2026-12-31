--  Access to an inherited subprogram with null or D is rejected if a call
--  must check a parameter null or S, S a subtype of the parent type: a call
--  through the access value would not.

--  TEST: error -gnatX0 -gnata
--  ERRORS: 2
--  EXPECT: access to inherited subprogram "Low" is not yet supported

procedure Opt_Inherit_Access_4 is
   package P is
      type R is record
         K : Integer := 1;
      end record;
      function Get return null or R;
      procedure Set (X : out null or R);
      type I is range 0 .. 100;
      subtype S is I range 1 .. 5;
      procedure Low (X : null or S);
      function Get return null or I;
      procedure Set (X : out null or I);
   end P;
   package body P is
      function Get return null or R is (null);
      procedure Set (X : out null or R) is null;
      procedure Low (X : null or S) is null;
      function Get return null or I is (null);
      procedure Set (X : out null or I) is null;
   end P;
   type D is new P.R with Dynamic_Predicate => D.K > 3;
   type J is new P.I range 1 .. 50;
   type Acc is access procedure (X : null or J);
   Ptr : Acc := Low'Access;
begin
   null;
end Opt_Inherit_Access_4;
