--  Overriding with and without the indicator, hiding, renaming, access and
--  operators of inherited subprograms with null or D.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: Q.AFALSE
--  OUTPUT: Q.BFALSE
--  OUTPUT: P.C
--  OUTPUT: P.AFALSE
--  OUTPUT: P.BFALSE
--  OUTPUT: P.C
--  OUTPUT: QE.AFALSE
--  OUTPUT: QE.BFALSE
--  OUTPUT: PI.AFALSE
--  OUTPUT: PI.BFALSE
--  OUTPUT: FALSEFALSE
--  OUTPUT: FALSEFALSEFALSETRUE
--  OUTPUT: FALSE
--  OUTPUT:  9 6 42
--  OUTPUT:  9 6 42
--  OUTPUT:  19 2TRUE
--  OUTPUT: P.BFALSE
--  OUTPUT: P.BFALSE
--  OUTPUT:  42
--  OUTPUT:  42
--  OUTPUT:  43
--  OUTPUT: CE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: Q.AFALSE
--  OUTPUT: Q.BFALSE
--  OUTPUT: P.C
--  OUTPUT: P.AFALSE
--  OUTPUT: P.BFALSE
--  OUTPUT: P.C
--  OUTPUT: QE.AFALSE
--  OUTPUT: QE.BFALSE
--  OUTPUT: PI.AFALSE
--  OUTPUT: PI.BFALSE
--  OUTPUT: FALSEFALSE
--  OUTPUT: FALSEFALSEFALSETRUE
--  OUTPUT: FALSE
--  OUTPUT:  9 6 42
--  OUTPUT:  9 6 42
--  OUTPUT:  19 2TRUE
--  OUTPUT: P.BFALSE
--  OUTPUT: P.BFALSE
--  OUTPUT:  42
--  OUTPUT:  42
--  OUTPUT:  43
--  OUTPUT: CE

--  TEST: run -gnatX0 -gnatVa -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: Q.AFALSE
--  OUTPUT: Q.BFALSE
--  OUTPUT: P.C
--  OUTPUT: P.AFALSE
--  OUTPUT: P.BFALSE
--  OUTPUT: P.C
--  OUTPUT: QE.AFALSE
--  OUTPUT: QE.BFALSE
--  OUTPUT: PI.AFALSE
--  OUTPUT: PI.BFALSE
--  OUTPUT: FALSEFALSE
--  OUTPUT: FALSEFALSEFALSETRUE
--  OUTPUT: FALSE
--  OUTPUT:  9 6 42
--  OUTPUT:  9 6 42
--  OUTPUT:  19 2TRUE
--  OUTPUT: P.BFALSE
--  OUTPUT: P.BFALSE
--  OUTPUT:  42
--  OUTPUT:  42
--  OUTPUT:  43
--  OUTPUT: CE

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Inherit_Names is
   package P is
      type R is record K : Integer := 1; end record;
      subtype OI is null or R;
      procedure A (X : null or R);
      procedure B (X : null or R);
      procedure C (X : R);
      function F return null or R;
      function "<" (L, R : null or P.R) return Boolean;
      procedure Proc (X : in out null or R; Y : R; Z : in out R;
      W : out null or R);
      type I is range 1 .. 100;
      procedure A (X : null or I);
      procedure B (X : null or I);
      function "<" (L, R : null or I) return Boolean;
      function F return null or I;
      procedure Up (X : in out null or I);
   end P;
   package body P is
      procedure A (X : null or R) is begin Put_Line ("P.A" & Boolean'Image (X
         = null)); end;
      procedure B (X : null or R) is begin Put_Line ("P.B" & Boolean'Image (X
         = null)); end;
      procedure C (X : R) is begin Put_Line ("P.C"); end;
      function F return null or R is begin return R'(K => 42); end;
      function "<" (L, R : null or P.R) return Boolean is begin return L.K <
         R.K; end;
      procedure Proc (X : in out null or R; Y : R; Z : in out R;
      W : out null or R) is
      begin
         W := X; X := Y; Z.K := Z.K + 1;
      end;
      procedure A (X : null or I) is begin Put_Line ("PI.A" & Boolean'Image
         (X = null)); end;
      procedure B (X : null or I) is begin Put_Line ("PI.B" & Boolean'Image
         (X = null)); end;
      function "<" (L, R : null or I) return Boolean is
        (Integer (I'(L)) < Integer (I'(R)));
      function F return null or I is (42);
      procedure Up (X : in out null or I) is begin X := I'(X) + 1; end;
   end P;
   package Q is
      type D is new P.R;
      overriding procedure A (X : null or D);
      not overriding procedure New_One (X : null or D);
      procedure B (X : null or D);
      type E is new P.I;
      overriding procedure A (X : null or E);
      procedure B (X : null or E);
      overriding function "<" (L, R : null or E) return Boolean;
   end Q;
   package body Q is
      procedure A (X : null or D) is begin Put_Line ("Q.A" & Boolean'Image (X
         = null)); end;
      procedure B (X : null or D) is begin Put_Line ("Q.B" & Boolean'Image (X
         = null)); end;
      procedure New_One (X : null or D) is begin null; end;
      procedure A (X : null or E) is begin Put_Line ("QE.A" & Boolean'Image
         (X = null)); end;
      procedure B (X : null or E) is begin Put_Line ("QE.B" & Boolean'Image
         (X = null)); end;
      function "<" (L, R : null or E) return Boolean is (E'(L) > E'(R));
   end Q;
   package S0 is
      type D3 is new P.R;
   end S0;
   package S is
      type D2 is new P.R;
      type E2 is new P.I range 1 .. 50;
      procedure Ren (X : null or D2) renames B;
      function FF return null or D2 renames F;
      procedure RenP (X : in out null or D2; Y : D2; Z : in out D2;
      W : out null or D2) renames Proc;
      procedure RenU (X : in out null or E2) renames Up;
   end S;
   use P, Q, S;
   O : null or D := F;
   O2 : null or D2 := F;
   X  : null or E := F;
   X2 : null or E2 := F;
   Z : D := (K => 5);
   W : null or D;
   Z2 : D2 := (K => 5);
   W2 : null or D2;
   type Acc is access procedure (X : null or S0.D3);
   type AccF is access function return null or S0.D3;
   type AccP is access procedure (X : in out null or S0.D3; Y : S0.D3;
   Z : in out S0.D3; W : out null or S0.D3);
   O3, W3 : null or S0.D3; Z3 : S0.D3;
   PA : Acc := S0.B'Access; PF : AccF := S0.F'Access;
   PP : AccP := S0.Proc'Access;
begin
   A (O); B (O); C (D'(O)); A (O2); B (O2); C (D2'(O2));
   A (X); B (X); A (X2); B (X2);
   Put_Line (Boolean'Image (O = null) & Boolean'Image (O2 = null));
   Put_Line (Boolean'Image (X < X) & Boolean'Image (E'(3) < X) &
      Boolean'Image (X2 < E2'(3)) & Boolean'Image (P.I'(3) < P.I'(4)));
   Put_Line (Boolean'Image (O2 < O2));
   Proc (O, (K => 9), Z, W); Put_Line (O.K'Image & Z.K'Image & W.K'Image);
   RenP (O2, (K => 9), Z2, W2);
   Put_Line (O2.K'Image & Z2.K'Image & W2.K'Image);
   PP (O3, (K => 19), Z3, W3);
   Put_Line (O3.K'Image & Z3.K'Image & Boolean'Image (W3 = null));
   Ren (O2); PA (O3); O3 := PF.all; Put_Line (O3.K'Image);
   Put_Line (FF.K'Image);
   RenU (X2); Put_Line (E2'(X2)'Image);
   X2 := 50;
   begin RenU (X2); exception when Constraint_Error => Put_Line ("CE"); end;
end Opt_Inherit_Names;
