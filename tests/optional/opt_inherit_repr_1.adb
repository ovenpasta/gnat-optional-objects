--  A derived type with a record representation clause: the value of an
--  optional object does not have the representation of a value of the parent
--  type, and the call of an inherited subprogram with null or D is rejected.

--  TEST: error -gnatX0 -gnata
--  ERRORS: 2
--  EXPECT: actual for "X" cannot be passed to inherited subprogram "Op"
--  EXPECT: type "D" does not have the representation of type "R"

procedure Opt_Inherit_Repr_1 is
   package P is
      type R is record
         C : Character := 'c';
         K : Integer   := 1;
      end record;
      procedure Op (X : null or R);
      type A is array (1 .. 4) of Boolean;
      procedure Op (X : null or A);
      type U is array (Positive range <>) of Integer;
      procedure Op (X : null or U);
      type V (N : Integer) is record
         K : Integer := N;
      end record;
      procedure Op (X : null or V);
      type E is (Red, Green, Blue);
      procedure Op (X : null or E);
      type I is range 1 .. 100;
      procedure Op (X : null or I);
   end P;

   package body P is
      procedure Op (X : null or R) is null;
      procedure Op (X : null or A) is null;
      procedure Op (X : null or U) is null;
      procedure Op (X : null or V) is null;
      procedure Op (X : null or E) is null;
      procedure Op (X : null or I) is null;
   end P;

   package Q is
   type D is new P.R;
      for D use record
         K at 0 range 0 .. 31;
         C at 4 range 0 .. 7;
      end record;
   end Q;
   X : null or Q.D;
begin
   Q.Op (X);
end Opt_Inherit_Repr_1;
