--  Calls of an abstract subprogram with null or D that hides an inherited
--  one, and of an inherited one that is abstract.

--  TEST: error -gnatX0 -gnata
--  ERRORS: 2
--  EXPECT: cannot call abstract operation "A"
--  EXPECT: cannot call abstract operation "B"

procedure Opt_Inherit_Abstract is
   package P is
      type R is record K : Integer := 1; end record;
      function F return null or R;
      type I is range 1 .. 100;
      function F return null or I;
      procedure A (X : null or I);
      procedure A (X : null or R);
      procedure B (X : null or R) is abstract;
   end P;
   package body P is
      function F return null or R is (null);
      function F return null or I is (null);
      procedure A (X : null or I) is null;
      procedure A (X : null or R) is null;
   end P;
   package Q is
      type E is new P.R;
      type G is new P.R;
      procedure A (X : null or G) is abstract;
      type H is new P.R;
   end Q;
   package body Q is
   end Q;
   use Q;
   VG : null or G;
   VH : null or H;
begin
   A (VG); A (VH); B (VH);
end Opt_Inherit_Abstract;
