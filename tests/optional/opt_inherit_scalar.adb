--  Subprograms of a scalar type with parameters and results null or T,
--  inherited with null or D by a derived type with a range: all modes,
--  defaults, null or S for a subtype S of the parent type, an operator, an
--  access parameter, and a type derived from the derived type.

--  TEST: run -gnatX0 -gnata
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT:  null
--  OUTPUT:  3
--  OUTPUT:  null
--  OUTPUT:  4
--  OUTPUT:  1
--  OUTPUT:  6
--  OUTPUT: low 6
--  OUTPUT:  9
--  OUTPUT:  20
--  OUTPUT: low CE 20
--  OUTPUT: set CE 20
--  OUTPUT: get CE 20
--  OUTPUT: inclow CE 20
--  OUTPUT: getnest CE 20
--  OUTPUT:  21
--  OUTPUT: bump ok 21
--  OUTPUT: decl CE 21
--  OUTPUT:  null
--  OUTPUT:  33
--  OUTPUT:  34
--  OUTPUT:  0
--  OUTPUT:  35
--  OUTPUT: def null 5 7
--  OUTPUT: def 33 5 7
--  OUTPUT: def null 33 3
--  OUTPUT: def 3 null 7
--  OUTPUT: bump CE 50
--  OUTPUT:  15
--  OUTPUT:  30
--  OUTPUT:  null
--  OUTPUT:  4
--  OUTPUT:  5
--  OUTPUT:  11
--  OUTPUT: def 11 5 7
--  OUTPUT: 77

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT:  null
--  OUTPUT:  3
--  OUTPUT:  null
--  OUTPUT:  4
--  OUTPUT:  1
--  OUTPUT:  6
--  OUTPUT: low 6
--  OUTPUT:  9
--  OUTPUT:  20
--  OUTPUT: low CE 20
--  OUTPUT: set CE 20
--  OUTPUT: get CE 20
--  OUTPUT: inclow CE 20
--  OUTPUT: getnest CE 20
--  OUTPUT:  21
--  OUTPUT: bump ok 21
--  OUTPUT: decl CE 21
--  OUTPUT:  null
--  OUTPUT:  33
--  OUTPUT:  34
--  OUTPUT:  0
--  OUTPUT:  35
--  OUTPUT: def null 5 7
--  OUTPUT: def 33 5 7
--  OUTPUT: def null 33 3
--  OUTPUT: def 3 null 7
--  OUTPUT: bump CE 50
--  OUTPUT:  15
--  OUTPUT:  30
--  OUTPUT:  null
--  OUTPUT:  4
--  OUTPUT:  5
--  OUTPUT:  11
--  OUTPUT: def 11 5 7
--  OUTPUT: 77

--  TEST: run -gnatX0 -gnatVa -gnata
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT:  null
--  OUTPUT:  3
--  OUTPUT:  null
--  OUTPUT:  4
--  OUTPUT:  1
--  OUTPUT:  6
--  OUTPUT: low 6
--  OUTPUT:  9
--  OUTPUT:  20
--  OUTPUT: low CE 20
--  OUTPUT: set CE 20
--  OUTPUT: get CE 20
--  OUTPUT: inclow CE 20
--  OUTPUT: getnest CE 20
--  OUTPUT:  21
--  OUTPUT: bump ok 21
--  OUTPUT: decl CE 21
--  OUTPUT:  null
--  OUTPUT:  33
--  OUTPUT:  34
--  OUTPUT:  0
--  OUTPUT:  35
--  OUTPUT: def null 5 7
--  OUTPUT: def 33 5 7
--  OUTPUT: def null 33 3
--  OUTPUT: def 3 null 7
--  OUTPUT: bump CE 50
--  OUTPUT:  15
--  OUTPUT:  30
--  OUTPUT:  null
--  OUTPUT:  4
--  OUTPUT:  5
--  OUTPUT:  11
--  OUTPUT: def 11 5 7
--  OUTPUT: 77

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Inherit_Scalar is
   package P is
      type Par is range 0 .. 100;
      subtype Small is Par range 0 .. 9;
      subtype Opt is null or Par;
      function Img (X : null or Par) return String;
      procedure Show (X : null or Par);
      procedure Low (X : null or Small);
      procedure Inc (X : in out null or Par; By : Par := 1);
      procedure Inc_Low (X : in out null or Small);
      procedure Set (X : out null or Par; To : Integer);
      function Get (X : Integer) return null or Par;
      function Next (X : null or Par) return null or Par;
      function Bump (X : in out null or Par) return null or Par;
      procedure Def (X : null or Par := null; Y : null or Par := 5;
      Z : Par := 7);
      function "+" (L, R : null or Par) return null or Par;
      function Nul return null or Par is (null);
      procedure Acc (X : access Opt);
   end P;
   package body P is
      function Img (X : null or Par) return String is
        (if X = null then " null" else Integer'Image (Integer (Par'(X))));
      procedure Show (X : null or Par) is begin Put_Line (Img (X)); end;
      procedure Low (X : null or Small) is begin Put_Line ("low" & Img (X));
      end;
      procedure Inc (X : in out null or Par; By : Par := 1) is
      begin
         if X = null then X := By; else X := X + By; end if;
      end;
      procedure Inc_Low (X : in out null or Small) is
      begin
         if X = null then X := 9; elsif X = 9 then X := null; else X := 9;
         end if;
      end;
      procedure Set (X : out null or Par; To : Integer) is
      begin
         if To < 0 then X := null; else X := Par (To); end if;
      end;
      function Get (X : Integer) return null or Par is
      begin
         if X < 0 then return null; end if;
         return Par (X);
      end Get;
      function Next (X : null or Par) return null or Par is
      begin
         if X = null then return 0; elsif X = 100 then return null;
         else return X + 1; end if;
      end;
      function Bump (X : in out null or Par) return null or Par is
      begin
         Inc (X); return X;
      end;
      procedure Def (X : null or Par := null; Y : null or Par := 5;
      Z : Par := 7) is
      begin
         Put_Line ("def" & Img (X) & Img (Y) & Z'Image);
      end;
      function "+" (L, R : null or Par) return null or Par is
        (if L = null then R elsif R = null then L else
         Par (Integer (Par'(L)) + Integer (Par'(R))));
      procedure Acc (X : access Opt) is
      begin X.all := 77; end;
   end P;
   type D is new P.Par range 0 .. 50;
   package Q is type E is new D; end Q;
   O : null or D := null;
   A : aliased null or D := null;
   F : null or Q.E := 4;
   procedure Try (N : String; X : access procedure) is
   begin
      X.all; Put_Line (N & " ok" & Img (O));
   exception when Constraint_Error => Put_Line (N & " CE" & Img (O));
   end;
   procedure Opt_Inherit_Scalar is begin Low (O); end;
   procedure T2 is begin Set (O, 80); end;
   procedure T3 is begin O := Get (80); end;
   procedure T4 is begin Inc_Low (O); end;
   procedure T5 is begin Show (Get (80)); end;
   procedure T6 is begin Show (Bump (O)); end;
   procedure T7 is X : null or D := Get (80); begin Show (X); end;
begin
   Show (O); Show (3); Show (null); Show (D'(4));
   Inc (O); Show (O); Inc (O, 5); Show (O);
   Low (O); Inc_Low (O); Show (O);
   Set (O, 20); Show (O);
   Try ("low", Opt_Inherit_Scalar'Access);
   Try ("set", T2'Access);
   Try ("get", T3'Access);
   Try ("inclow", T4'Access);
   Try ("getnest", T5'Access);
   Try ("bump", T6'Access);
   Try ("decl", T7'Access);
   O := Get (-1); Show (O);
   O := Get (33); Show (O);
   Show (Next (O)); Show (Next (null)); Show (Next (Next (O)));
   Def; Def (O); Def (Y => O, Z => 3); Def (3, null);
   Set (O, 50);
   Try ("bump", T6'Access);
   O := 10;
   O := O + D'(5); Show (O);
   Show (O + O);
   Show (Nul);
   Q.Show (F); Q.Inc (F); Q.Show (F); F := Q.Get (11); Q.Show (F); Q.Def (F);
   Acc (A'Access);
   if A = 77 then Put_Line ("77"); end if; end Opt_Inherit_Scalar;
