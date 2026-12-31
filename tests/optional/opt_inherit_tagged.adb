--  A type derived from a tagged type does not inherit the subprograms that
--  only have parameters or a result null or T. The others are inherited, and
--  their parameters null or T stay so.

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: C
--  OUTPUT: BFALSE

--  TEST: run -gnatX0 -O2 -gnatn
--  VALGRIND
--  OUTPUT: C
--  OUTPUT: BFALSE

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: C
--  OUTPUT: BFALSE

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Inherit_Tagged is
   package P is
      type R is tagged record K : Integer := 1; end record;
      procedure A (X : null or R);
      function F return null or R;
      procedure B (X : R; Y : null or R);
      procedure C (X : R);
   end P;
   package body P is
      procedure A (X : null or R) is begin Put_Line ("A"); end;
      function F return null or R is (null);
      procedure B (X : R; Y : null or R) is begin Put_Line ("B" &
         Boolean'Image (Y = null)); end;
      procedure C (X : R) is begin Put_Line ("C"); end;
   end P;
   package Q is
      type D is new P.R with null record;
   end Q;
   X : null or Q.D := Q.D'(K => 3);
   Z : null or P.R := P.R'(K => 3);
begin
   Q.C (Q.D'(X)); Q.B (Q.D'(X), Z);
end Opt_Inherit_Tagged;
