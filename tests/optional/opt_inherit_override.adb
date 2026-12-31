--  Overriding indicators of subprograms with null or D, whose parent type has
--  primitive subprograms with null or T.

--  TEST: error -gnatX0 -gnata
--  ERRORS: 3
--  EXPECT: subprogram "C" is not overriding
--  EXPECT: subprogram "A" overrides inherited operation
--  EXPECT: subprogram "F" overrides inherited operation

procedure Opt_Inherit_Override is
   package P is
      type R is record K : Integer := 1; end record;
      procedure A (X : null or R);
      function F return null or R;
      procedure N (X : null or R; Y : out Integer);
   end P;
   package body P is
      procedure A (X : null or R) is null;
      function F return null or R is (null);
      procedure N (X : null or R; Y : out Integer) is begin Y := 0; end;
   end P;
   package Q is
      type E is new P.R;
      overriding procedure C (X : null or E);
      not overriding procedure A (X : null or E);
      not overriding function F return null or E;
   end Q;
   package body Q is
      procedure A (X : null or E) is null;
      procedure C (X : null or E) is null;
      function F return null or E is (null);
   end Q;
begin
   null;
end Opt_Inherit_Override;
