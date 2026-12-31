--  An inherited subprogram changes the variable that is the index of the
--  actual: the predicate or the range is checked, after the call, for the
--  object that was passed.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: plain X(I) 5  ok
--  OUTPUT: plain X(I) 500 AE
--  OUTPUT: opt X(I) 5  ok
--  OUTPUT: opt X(I) 500 AE
--  OUTPUT: opt Y(I)(I) 5  ok
--  OUTPUT: opt Y(I)(I) 500 AE
--  OUTPUT: scal S(I) 5  ok
--  OUTPUT: scal S(I) 500 CE
--  OUTPUT: scal T(I)(I) 5  ok
--  OUTPUT: scal T(I)(I) 500 CE
--  OUTPUT:  500 500 5 5

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: plain X(I) 5  ok
--  OUTPUT: plain X(I) 500 AE
--  OUTPUT: opt X(I) 5  ok
--  OUTPUT: opt X(I) 500 AE
--  OUTPUT: opt Y(I)(I) 5  ok
--  OUTPUT: opt Y(I)(I) 500 AE
--  OUTPUT: scal S(I) 5  ok
--  OUTPUT: scal S(I) 500 CE
--  OUTPUT: scal T(I)(I) 5  ok
--  OUTPUT: scal T(I)(I) 500 CE
--  OUTPUT:  500 500 5 5

--  TEST: run -gnatX0 -gnatVa -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: plain X(I) 5  ok
--  OUTPUT: plain X(I) 500 AE
--  OUTPUT: opt X(I) 5  ok
--  OUTPUT: opt X(I) 500 AE
--  OUTPUT: opt Y(I)(I) 5  ok
--  OUTPUT: opt Y(I)(I) 500 AE
--  OUTPUT: scal S(I) 5  ok
--  OUTPUT: scal S(I) 500 CE
--  OUTPUT: scal T(I)(I) 5  ok
--  OUTPUT: scal T(I)(I) 500 CE
--  OUTPUT:  500 500 5 5

with Ada.Text_IO; use Ada.Text_IO; with Ada.Assertions;
procedure Opt_Inherit_Index is
   I : Integer := 1;
   package P is
   type R is record K, L : Integer := 0; end record;
   procedure Opt (X : in out null or R; K : Integer);
   type S is range 0 .. 1000;
   procedure Opt (X : in out null or S; K : Integer);
   end P;
   package body P is
   procedure Opt (X : in out null or R; K : Integer) is begin I := 2;
   X := (K, 0); end;
   procedure Opt (X : in out null or S; K : Integer) is begin I := 2;
   X := S (K); end;
   end P;
   type D is new P.R with Dynamic_Predicate => D.K < 100;
   procedure Plain (X : in out D; K : Integer) is begin I := 2; X.K := K; end;
   type DS is new P.S range 0 .. 99;
   type A is array (1 .. 2) of null or D;
   type AN is array (1 .. 2) of null or A;
   type AS is array (1 .. 2) of null or DS;
   type ASN is array (1 .. 2) of null or AS;
   X : A := (D'(1, 1), null);
   Y : AN := (X, null);
   S : AS := (1, 200 - 199); T : ASN := (S, null);
   generic with procedure X; procedure Try (S : String);
   procedure Try (S : String) is begin I := 1; X; Put_Line (S & " ok");
   exception when Constraint_Error => Put_Line (S & " CE");
     when Program_Error => Put_Line (S & " PE");
     when Ada.Assertions.Assertion_Error => Put_Line (S & " AE"); end;
   procedure A1 is begin Plain (X (I), 5); end; procedure T1 is new Try (A1);
   procedure A2 is begin Plain (X (I), 500); end; procedure T2 is new Try (A2);
   procedure A3 is begin Opt (X (I), 5); end; procedure T3 is new Try (A3);
   procedure A4 is begin Opt (X (I), 500); end; procedure T4 is new Try (A4);
   procedure A5 is begin Opt (Y (I) (I), 5); end; procedure T5 is new Try (A5);
   procedure A6 is begin Opt (Y (I) (I), 500); end;
   procedure T6 is new Try (A6);
   procedure A7 is begin Opt (S (I), 5); end; procedure T7 is new Try (A7);
   procedure A8 is begin Opt (S (I), 500); end; procedure T8 is new Try (A8);
   procedure A9 is begin Opt (T (I) (I), 5); end; procedure T9 is new Try (A9);
   procedure A10 is begin Opt (T (I) (I), 500); end;
   procedure T10 is new Try (A10);
begin
   T1 ("plain X(I) 5 "); T2 ("plain X(I) 500");  X (1) := D'(1, 1);
   T3 ("opt X(I) 5 "); T4 ("opt X(I) 500"); T5 ("opt Y(I)(I) 5 ");
   T6 ("opt Y(I)(I) 500");
   T7 ("scal S(I) 5 "); T8 ("scal S(I) 500"); T9 ("scal T(I)(I) 5 ");
   T10 ("scal T(I)(I) 500");
   Put_Line (X (1).K'Image & Y (1) (1).K'Image & DS'(S (1))'Image & DS'(T (1)
      (1))'Image);
end;
