--  Inherited subprograms with null or D for all the classes of scalar types:
--  the values that come back are checked against the range and the predicate
--  of D, and against the subtype of the actual.

--  TEST: run -gnatX0 -gnata
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: --- 0
--  OUTPUT: I CE
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J ok
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J ok
--  OUTPUT: K ok
--  OUTPUT: null,null,null,null,null,null,null,null
--  OUTPUT: --- 1
--  OUTPUT:  1I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT:  1, 1, 1.00000E+00, 1.0,A,FALSE,null, 1
--  OUTPUT: --- 2
--  OUTPUT:  2I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT:  2, 2, 2.00000E+00, 2.0,B,FALSE,null, 2
--  OUTPUT: --- 3
--  OUTPUT:  3I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT:  3, 3, 3.00000E+00, 3.0,B,FALSE,null, 3
--  OUTPUT: --- 7
--  OUTPUT:  7I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J AE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J AE
--  OUTPUT: K ok
--  OUTPUT:  7, 7, 7.00000E+00, 3.0,B,FALSE,null, 7
--  OUTPUT: --- 11
--  OUTPUT:  11I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT: I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT:  11, 7, 7.00000E+00, 3.0,B,FALSE, 11, 7
--  OUTPUT: --- 50
--  OUTPUT:  50I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT: I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT:  50, 7, 7.00000E+00, 3.0,B,FALSE, 50, 7
--  OUTPUT: --- 150
--  OUTPUT: I CE
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K CE
--  OUTPUT: I CE
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K CE
--  OUTPUT:  50, 7, 7.00000E+00, 3.0,B,FALSE, 50, 7
--  OUTPUT:  9 1
--  OUTPUT: S1 CE
--  OUTPUT: S2 CE
--  OUTPUT: null
--  OUTPUT:  8
--  OUTPUT: S3 CE
--  OUTPUT:  8
--  OUTPUT: S4 AE
--  OUTPUT:  8
--  OUTPUT:  6
--  OUTPUT: null
--  OUTPUT: yes
--  OUTPUT:  4

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: --- 0
--  OUTPUT: I CE
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J ok
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J ok
--  OUTPUT: K ok
--  OUTPUT: null,null,null,null,null,null,null,null
--  OUTPUT: --- 1
--  OUTPUT:  1I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT:  1, 1, 1.00000E+00, 1.0,A,FALSE,null, 1
--  OUTPUT: --- 2
--  OUTPUT:  2I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT:  2, 2, 2.00000E+00, 2.0,B,FALSE,null, 2
--  OUTPUT: --- 3
--  OUTPUT:  3I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT:  3, 3, 3.00000E+00, 3.0,B,FALSE,null, 3
--  OUTPUT: --- 7
--  OUTPUT:  7I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J AE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J AE
--  OUTPUT: K ok
--  OUTPUT:  7, 7, 7.00000E+00, 3.0,B,FALSE,null, 7
--  OUTPUT: --- 11
--  OUTPUT:  11I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT: I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT:  11, 7, 7.00000E+00, 3.0,B,FALSE, 11, 7
--  OUTPUT: --- 50
--  OUTPUT:  50I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT: I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT:  50, 7, 7.00000E+00, 3.0,B,FALSE, 50, 7
--  OUTPUT: --- 150
--  OUTPUT: I CE
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K CE
--  OUTPUT: I CE
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K CE
--  OUTPUT:  50, 7, 7.00000E+00, 3.0,B,FALSE, 50, 7
--  OUTPUT:  9 1
--  OUTPUT: S1 CE
--  OUTPUT: S2 CE
--  OUTPUT: null
--  OUTPUT:  8
--  OUTPUT: S3 CE
--  OUTPUT:  8
--  OUTPUT: S4 AE
--  OUTPUT:  8
--  OUTPUT:  6
--  OUTPUT: null
--  OUTPUT: yes
--  OUTPUT:  4

--  TEST: run -gnatX0 -gnatVa -gnata
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: --- 0
--  OUTPUT: I CE
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J ok
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J ok
--  OUTPUT: K ok
--  OUTPUT: null,null,null,null,null,null,null,null
--  OUTPUT: --- 1
--  OUTPUT:  1I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L ok
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT:  1, 1, 1.00000E+00, 1.0,A,FALSE,null, 1
--  OUTPUT: --- 2
--  OUTPUT:  2I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E ok
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT:  2, 2, 2.00000E+00, 2.0,B,FALSE,null, 2
--  OUTPUT: --- 3
--  OUTPUT:  3I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X ok
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K ok
--  OUTPUT:  3, 3, 3.00000E+00, 3.0,B,FALSE,null, 3
--  OUTPUT: --- 7
--  OUTPUT:  7I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J AE
--  OUTPUT: K ok
--  OUTPUT: I ok
--  OUTPUT: M ok
--  OUTPUT: F ok
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J AE
--  OUTPUT: K ok
--  OUTPUT:  7, 7, 7.00000E+00, 3.0,B,FALSE,null, 7
--  OUTPUT: --- 11
--  OUTPUT:  11I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT: I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT:  11, 7, 7.00000E+00, 3.0,B,FALSE, 11, 7
--  OUTPUT: --- 50
--  OUTPUT:  50I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT: I ok
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J ok
--  OUTPUT: K AE
--  OUTPUT:  50, 7, 7.00000E+00, 3.0,B,FALSE, 50, 7
--  OUTPUT: --- 150
--  OUTPUT: I CE
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K CE
--  OUTPUT: I CE
--  OUTPUT: M CE
--  OUTPUT: F CE
--  OUTPUT: X CE
--  OUTPUT: E CE
--  OUTPUT: L CE
--  OUTPUT: J CE
--  OUTPUT: K CE
--  OUTPUT:  50, 7, 7.00000E+00, 3.0,B,FALSE, 50, 7
--  OUTPUT:  9 1
--  OUTPUT: S1 CE
--  OUTPUT: S2 CE
--  OUTPUT: null
--  OUTPUT:  8
--  OUTPUT: S3 CE
--  OUTPUT:  8
--  OUTPUT: S4 AE
--  OUTPUT:  8
--  OUTPUT:  6
--  OUTPUT: null
--  OUTPUT: yes
--  OUTPUT:  4

with Ada.Text_IO; use Ada.Text_IO; with Ada.Assertions;
procedure Opt_Inherit_Scalar_2 is
   package P is
      type I is range -1000 .. 1000;
      function Img (X : null or I) return String;
      procedure Put (X : in out null or I; V : Integer);
      procedure PutO (X : out null or I; V : Integer);
      function Get (V : Integer) return null or I;
      type M is mod 256;
      function Img (X : null or M) return String;
      procedure Put (X : in out null or M; V : Integer);
      function Get (V : Integer) return null or M;
      type F is digits 6;
      function Img (X : null or F) return String;
      procedure Put (X : in out null or F; V : Integer);
      function Get (V : Integer) return null or F;
      type X is delta 0.1 range -100.0 .. 100.0;
      function Img (X : null or P.X) return String;
      procedure Put (X : in out null or P.X; V : Integer);
      function Get (V : Integer) return null or P.X;
      type E is (A, B, C, D);
      function Img (X : null or E) return String;
      procedure Put (X : in out null or E; V : Integer);
      function Get (V : Integer) return null or E;
      type L is (False, True);
      function Img (X : null or L) return String;
      procedure Put (X : in out null or L; V : Integer);
      function Get (V : Integer) return null or L;
   end P;
   package body P is
      function Img (X : null or I) return String is (if X = null then "null"
         else I'(X)'Image);
      procedure Put (X : in out null or I;
      V : Integer) is begin if V = 0 then X := null; else X := I (V); end if;
      end;
      procedure PutO (X : out null or I;
      V : Integer) is begin if V = 0 then X := null; else X := I (V); end if;
      end;
      function Get (V : Integer) return null or I is begin if V = 0 then
         return null; else return I (V); end if; end;
      function Img (X : null or M) return String is (if X = null then "null"
         else M'(X)'Image);
      procedure Put (X : in out null or M;
      V : Integer) is begin if V = 0 then X := null; else X := M (V); end if;
      end;
      function Get (V : Integer) return null or M is begin if V = 0 then
         return null; else return M (V); end if; end;
      function Img (X : null or F) return String is (if X = null then "null"
         else F'(X)'Image);
      procedure Put (X : in out null or F;
      V : Integer) is begin if V = 0 then X := null; else X := F (V); end if;
      end;
      function Get (V : Integer) return null or F is begin if V = 0 then
         return null; else return F (V); end if; end;
      function Img (X : null or P.X) return String is (if X = null then
         "null" else P.X'(X)'Image);
      procedure Put (X : in out null or P.X;
      V : Integer) is begin if V = 0 then X := null; else X := P.X (V);
      end if; end;
      function Get (V : Integer) return null or P.X is begin if V = 0 then
         return null; else return P.X (V); end if; end;
      function Img (X : null or E) return String is (if X = null then "null"
         else E'(X)'Image);
      procedure Put (X : in out null or E;
      V : Integer) is begin if V = 0 then X := null; else X := E'Val (V - 1);
      end if; end;
      function Get (V : Integer) return null or E is begin if V = 0 then
         return null; else return E'Val (V - 1); end if; end;
      function Img (X : null or L) return String is (if X = null then "null"
         else L'(X)'Image);
      procedure Put (X : in out null or L;
      V : Integer) is begin if V = 0 then X := null; else X := L'Val (V - 1);
      end if; end;
      function Get (V : Integer) return null or L is begin if V = 0 then
         return null; else return L'Val (V - 1); end if; end;
   end P;
   package Q is
      type I2 is new P.I range 1 .. 100;
      type M2 is new P.M range 0 .. 9;
      type F2 is new P.F range 0.0 .. 10.0;
      type X2 is new P.X range 0.0 .. 5.0;
      type E2 is new P.E range P.A .. P.B;
      type L2 is new P.L range P.False .. P.False;
   end Q;
   package R is
      type I3 is new Q.I2 range 5 .. 50 with Dynamic_Predicate => I3 /= 7;
      type I4 is new Q.I2 with Static_Predicate => I4 in 1 .. 9 | 20;
   end R;
   use Q, R;
   N : Natural := 0;
   type Rec is record
      I : null or I2; M : null or M2; F : null or F2; X : null or X2;
      E : null or E2; L : null or L2; J : null or I3; K : null or I4;
   end record;
   V : Rec;
   procedure Try (N : String; P : access procedure) is
   begin
      P.all; Put_Line (N & " ok");
   exception when Constraint_Error => Put_Line (N & " CE");
     when Ada.Assertions.Assertion_Error => Put_Line (N & " AE");
   end;
   procedure All_V (K : Integer) is
      procedure Opt_Inherit_D is begin Put (V.I, K); V.I := Get (K);
      Put (Img (I2'(Get (K)))); end;
      procedure P2 is begin Put (V.M, K); V.M := Get (K); end;
      procedure P3 is begin Put (V.F, K); V.F := Get (K); end;
      procedure P4 is begin Put (V.X, K); V.X := Get (K); end;
      procedure P5 is begin Put (V.E, K); V.E := Get (K); end;
      procedure P6 is begin Put (V.L, K); V.L := Get (K); end;
      procedure P7 is begin Put (V.J, K); V.J := Get (K); PutO (V.J, K); end;
      procedure P8 is begin Put (V.K, K); V.K := Get (K); PutO (V.K, K); end;
      procedure G1 is begin V.I := Get (K); end;
      procedure G2 is begin V.M := Get (K); end;
      procedure G3 is begin V.F := Get (K); end;
      procedure G4 is begin V.X := Get (K); end;
      procedure G5 is begin V.E := Get (K); end;
      procedure G6 is begin V.L := Get (K); end;
      procedure G7 is begin V.J := Get (K); end;
      procedure G8 is begin V.K := Get (K); end;
   begin
      Put_Line ("---" & K'Image);
      Try ("I", Opt_Inherit_D'Access); Try ("M", P2'Access);
      Try ("F", P3'Access); Try ("X", P4'Access); Try ("E", P5'Access);
      Try ("L", P6'Access); Try ("J", P7'Access); Try ("K", P8'Access);
      Try ("I", G1'Access); Try ("M", G2'Access); Try ("F", G3'Access);
      Try ("X", G4'Access); Try ("E", G5'Access); Try ("L", G6'Access);
      Try ("J", G7'Access); Try ("K", G8'Access);
      Put_Line (Img (V.I) & "," & Img (V.M) & "," & Img (V.F) & "," & Img
         (V.X) & "," & Img (V.E) & "," & Img (V.L) & "," & Img (V.J) & "," &
         Img (V.K));
   end;
   subtype Sm is I2 range 1 .. 10;
   type Ar is array (1 .. 3) of null or Sm;
   T : Ar := (1, null, 3);
   Vv : null or I2 with Volatile;
   function Ix return Integer is begin N := N + 1; return N; end;
   procedure S1 is begin Put (T (2), 11); end;
   procedure S2 is begin T (2) := Get (11); end;
   function Rt (K : Integer) return null or I3 is begin return Get (K); end;
   subtype OI2 is null or I2; subtype OI3 is null or I3;
   procedure S3 is begin Put (OI2 (V.J), 77); end;
   procedure S4 is begin V.J := Rt (7); end;
begin
   for K in 0 .. 3 loop All_V (K); end loop; All_V (7); All_V (11);
   All_V (50); All_V (150);
   Put (T (Ix), 9); Put_Line (Img (T (1)) & N'Image);
   Try ("S1", S1'Access); Try ("S2", S2'Access);  Put_Line (Img (T (2)));
   V.J := 9;
   Put (OI2 (V.J), 8); Put_Line (Img (V.J));
   Try ("S3", S3'Access); Put_Line (Img (V.J));  Try ("S4", S4'Access);
   Put_Line (Img (OI2 (V.J)));
   Put (Vv, 6); Put_Line (Img (Vv)); Vv := Get (0); Put_Line (Img (Vv));
   if Img (I2'(Get (3))) = Img (I2'(3)) and then (for all Z in 1 .. 3 => Img
      (T (Z)) /= "") then Put_Line ("yes"); end if;
   Put_Line (Img (I2'(declare C : constant OI2 := Get (4); begin C)));
end Opt_Inherit_Scalar_2;
