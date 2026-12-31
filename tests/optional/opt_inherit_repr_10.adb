--  A derived type with a record representation clause: its optional objects
--  do not have the representation of those of the parent type (Access
--  attribute of an inherited subprogram).

--  TEST: error -gnatX0 -gnata
--  ERRORS: 2
--  EXPECT: formal "X" of inherited subprogram "Op" cannot be used
--  EXPECT: type "D" does not have the representation of type "R"

procedure Opt_Inherit_Repr_10 is
   package P is
      type R is record
         C : Character := 'c';
         K : Integer   := 1;
      end record;
      procedure Op (X : null or R);
      function Get return null or R;
   end P;
   package body P is
      procedure Op (X : null or R) is null;
      function Get return null or R is (null);
   end P;
   package Q is
      type D is new P.R;
      for D use record
         K at 0 range 0 .. 31;
         C at 4 range 0 .. 7;
      end record;
   end Q;
   type Acc is access procedure (X : null or Q.D);
   V : Acc;
begin
   V := Q.Op'Access;
end Opt_Inherit_Repr_10;
