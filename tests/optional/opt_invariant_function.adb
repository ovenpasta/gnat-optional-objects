--  The Type_Invariant of a type D calls a function with a parameter null or
--  D: record, tagged, array, recursive and controlled types, a type with a
--  discriminant, and an invariant of the full view.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec ok
--  OUTPUT: tagged ok
--  OUTPUT: array ok
--  OUTPUT: recursive ok
--  OUTPUT: controlled ok
--  OUTPUT: discr ok
--  OUTPUT: opt ok
--  OUTPUT: full view ok
--  OUTPUT: rec AE
--  OUTPUT: tagged AE
--  OUTPUT: array AE
--  OUTPUT: recursive AE
--  OUTPUT: controlled AE
--  OUTPUT: discr AE
--  OUTPUT: opt AE
--  OUTPUT: full view AE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec ok
--  OUTPUT: tagged ok
--  OUTPUT: array ok
--  OUTPUT: recursive ok
--  OUTPUT: controlled ok
--  OUTPUT: discr ok
--  OUTPUT: opt ok
--  OUTPUT: full view ok
--  OUTPUT: rec AE
--  OUTPUT: tagged AE
--  OUTPUT: array AE
--  OUTPUT: recursive AE
--  OUTPUT: controlled AE
--  OUTPUT: discr AE
--  OUTPUT: opt AE
--  OUTPUT: full view AE

--  TEST: run -gnatX0 -gnatVa -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec ok
--  OUTPUT: tagged ok
--  OUTPUT: array ok
--  OUTPUT: recursive ok
--  OUTPUT: controlled ok
--  OUTPUT: discr ok
--  OUTPUT: opt ok
--  OUTPUT: full view ok
--  OUTPUT: rec AE
--  OUTPUT: tagged AE
--  OUTPUT: array AE
--  OUTPUT: recursive AE
--  OUTPUT: controlled AE
--  OUTPUT: discr AE
--  OUTPUT: opt AE
--  OUTPUT: full view AE

--  TEST: run -gnatX0 -O2 -gnatN -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec ok
--  OUTPUT: tagged ok
--  OUTPUT: array ok
--  OUTPUT: recursive ok
--  OUTPUT: controlled ok
--  OUTPUT: discr ok
--  OUTPUT: opt ok
--  OUTPUT: full view ok
--  OUTPUT: rec AE
--  OUTPUT: tagged AE
--  OUTPUT: array AE
--  OUTPUT: recursive AE
--  OUTPUT: controlled AE
--  OUTPUT: discr AE
--  OUTPUT: opt AE
--  OUTPUT: full view AE

with Ada.Text_IO; use Ada.Text_IO; with Ada.Assertions; with Ada.Finalization;
procedure Opt_Invariant_Function is
   package Q is
      type D is private with Type_Invariant => Ok (D);
      function Ok (X : null or D) return Boolean;
      procedure Set (X : in out D; K : Integer);
      procedure Oset (X : in out null or D; K : Integer);
      type T is tagged private with Type_Invariant => Okt (T);
      function Okt (X : null or T) return Boolean;
      procedure Set (X : in out T; K : Integer);
      type A is private with Type_Invariant => Oka (A);
      function Oka (X : null or A) return Boolean;
      procedure Set (X : in out A; K : Integer);
      type S is private with Type_Invariant => Oks (S, null) and then Oks
         (null, S);
      function Oks (X, Y : null or S) return Boolean;
      procedure Set (X : in out S; K : Integer);
      type C is private with Type_Invariant => Okc (C);
      function Okc (X : null or C) return Boolean;
      procedure Set (X : in out C; K : Integer);
      type V (N : Natural) is private with Type_Invariant => Okv (V);
      function Okv (X : null or V) return Boolean;
      procedure Set (X : in out V; K : Integer);
      type L is private;
      procedure Set (X : in out L; K : Integer);
   private
      type D is record K : Integer := 1; end record;
      type T is tagged record K : Integer := 1; end record;
      type A is array (1 .. 2) of Integer with Default_Component_Value => 1;
      type S is record K : Integer := 1; N : null or S; end record;
      type C is new Ada.Finalization.Controlled with record K : Integer := 1;
      end record;
      type V (N : Natural) is record K : Integer := 1; Z : String (1 .. N);
      end record;
      type L is record K : Integer := 1; N : null or L;
      end record with Type_Invariant => Okl (L);
      function Okl (X : null or L) return Boolean is (X = null or else X.K <
         10);
   end Q;
   package body Q is
      function Ok (X : null or D) return Boolean is (X = null or else X.K <
         10);
      procedure Set (X : in out D; K : Integer) is begin X.K := K; end;
      procedure Oset (X : in out null or D;
      K : Integer) is begin X := D'(K => K); end;
      function Okt (X : null or T) return Boolean is (X = null or else X.K <
         10);
      procedure Set (X : in out T; K : Integer) is begin X.K := K; end;
      function Oka (X : null or A) return Boolean is (X = null or else X (2)
         < 10);
      procedure Set (X : in out A; K : Integer) is begin X (2) := K; end;
      function Oks (X, Y : null or S) return Boolean is ((X = null or else
         X.K < 10) and then (Y = null or else Y.K < 9));
      procedure Set (X : in out S; K : Integer) is begin X.K := K; end;
      function Okc (X : null or C) return Boolean is (X = null or else X.K <
         10);
      procedure Set (X : in out C; K : Integer) is begin X.K := K; end;
      function Okv (X : null or V) return Boolean is (X = null or else X.K <
         10);
      procedure Set (X : in out V; K : Integer) is begin X.K := K; end;
      procedure Set (X : in out L; K : Integer) is begin X.K := K; end;
   end Q;
   use Q;
   Xd : D; Xt : T; Xa : A; Xs : S; Xc : C; Xv : V (5); Od : null or D; Xl : L;
   generic with procedure X; procedure Try (N : String);
   procedure Try (N : String) is begin X; Put_Line (N & " ok");
   exception when Ada.Assertions.Assertion_Error => Put_Line (N & " AE"); end;
   I : Integer := 5;
   procedure Opt_Inherit_D is begin Set (Xd, I); end;
   procedure T1 is new Try (Opt_Inherit_D);
   procedure P2 is begin Set (Xt, I); end; procedure T2 is new Try (P2);
   procedure P3 is begin Set (Xa, I); end; procedure T3 is new Try (P3);
   procedure P4 is begin Set (Xs, I); end; procedure T4 is new Try (P4);
   procedure P5 is begin Set (Xc, I); end; procedure T5 is new Try (P5);
   procedure P6 is begin Set (Xv, I); end; procedure T6 is new Try (P6);
   procedure P7 is begin Oset (Od, I); end; procedure T7 is new Try (P7);
   procedure P9 is begin Set (Xl, I); end; procedure T9 is new Try (P9);
begin
   for J in 1 .. 2 loop
      T1 ("rec"); T2 ("tagged"); T3 ("array"); T4 ("recursive");
      T5 ("controlled"); T6 ("discr"); T7 ("opt"); T9 ("full view"); I := 50;
   end loop;
end Opt_Invariant_Function;
