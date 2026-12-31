--  Inherited subprograms with null or D, D composite: places of the call and
--  of the actual, predicates of a derived type and of a type derived from it,
--  exceptions in the callee, releases.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: 1 PE
--  OUTPUT:  5
--  OUTPUT: 2 PE
--  OUTPUT: 3 AE
--  OUTPUT: 4 AE
--  OUTPUT: 7 AE
--  OUTPUT: 8 AE
--  OUTPUT: null
--  OUTPUT: null 3
--  OUTPUT: 12 ok
--  OUTPUT: fine
--  OUTPUT: 13 ok
--  OUTPUT:  9 9 9
--  OUTPUT: 15 ok
--  OUTPUT:  3 4 5
--  OUTPUT: 16 ok
--  OUTPUT:  44
--  OUTPUT: null
--  OUTPUT: 17 ok
--  OUTPUT: 18 AE
--  OUTPUT:  50
--  OUTPUT:  3
--  OUTPUT: 19 ok
--  OUTPUT:  3
--  OUTPUT: 20 ok
--  OUTPUT: 21 CE
--  OUTPUT: yyyyy
--  OUTPUT: xx
--  OUTPUT: null

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: 1 PE
--  OUTPUT:  5
--  OUTPUT: 2 PE
--  OUTPUT: 3 AE
--  OUTPUT: 4 AE
--  OUTPUT: 7 AE
--  OUTPUT: 8 AE
--  OUTPUT: null
--  OUTPUT: null 3
--  OUTPUT: 12 ok
--  OUTPUT: fine
--  OUTPUT: 13 ok
--  OUTPUT:  9 9 9
--  OUTPUT: 15 ok
--  OUTPUT:  3 4 5
--  OUTPUT: 16 ok
--  OUTPUT:  44
--  OUTPUT: null
--  OUTPUT: 17 ok
--  OUTPUT: 18 AE
--  OUTPUT:  50
--  OUTPUT:  3
--  OUTPUT: 19 ok
--  OUTPUT:  3
--  OUTPUT: 20 ok
--  OUTPUT: 21 CE
--  OUTPUT: yyyyy
--  OUTPUT: xx
--  OUTPUT: null

--  TEST: run -gnatX0 -gnatVa -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: 1 PE
--  OUTPUT:  5
--  OUTPUT: 2 PE
--  OUTPUT: 3 AE
--  OUTPUT: 4 AE
--  OUTPUT: 7 AE
--  OUTPUT: 8 AE
--  OUTPUT: null
--  OUTPUT: null 3
--  OUTPUT: 12 ok
--  OUTPUT: fine
--  OUTPUT: 13 ok
--  OUTPUT:  9 9 9
--  OUTPUT: 15 ok
--  OUTPUT:  3 4 5
--  OUTPUT: 16 ok
--  OUTPUT:  44
--  OUTPUT: null
--  OUTPUT: 17 ok
--  OUTPUT: 18 AE
--  OUTPUT:  50
--  OUTPUT:  3
--  OUTPUT: 19 ok
--  OUTPUT:  3
--  OUTPUT: 20 ok
--  OUTPUT: 21 CE
--  OUTPUT: yyyyy
--  OUTPUT: xx
--  OUTPUT: null

with Ada.Text_IO; use Ada.Text_IO; with Ada.Assertions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Unchecked_Deallocation;
procedure Opt_Inherit_Boxed_2 is
   Many : constant Integer := Integer'Value ("5");
   package C is
      subtype Ct is Unbounded_String;
      type R is record V : Ct; K : Integer := 0; end record;
      function Mk (K : Integer) return R;
      function Get (K : Integer) return null or R;
      procedure Set (X : in out null or R; K : Integer);
      procedure Out_It (X : out null or R; K : Integer);
      procedure Fail (X : in out null or R; K : Integer);
      function Img (X : null or R) return String;
      function Id (X : null or R) return null or R;
      type Dis (N : Natural) is record S : String (1 .. N); end record;
      function Get (K : Integer) return null or Dis;
      procedure Set (X : in out null or Dis; K : Integer);
      function Img (X : null or Dis) return String;
   end C;
   package body C is
      function Mk (K : Integer) return R is begin return X : R do X.K := K;
      X.V := To_Unbounded_String ("a string on the heap" & K'Image);
      end return; end;
      function Get (K : Integer) return null or R is begin if K < 0 then
         return null; else return Mk (K); end if; end;
      procedure Set (X : in out null or R;
      K : Integer) is begin if K < 0 then X := null; else X := Mk (K);
      end if; end;
      procedure Out_It (X : out null or R;
      K : Integer) is begin if K >= 0 then X := Mk (K); end if; end;
      procedure Fail (X : in out null or R;
      K : Integer) is begin X := Mk (K); raise Program_Error; end;
      function Img (X : null or R) return String is (if X = null then "null"
         elsif Length (X.V) < 20 then "bad" else X.K'Image);
      function Id (X : null or R) return null or R is (X);
      function Get (K : Integer) return null or Dis is begin if K < 0 then
         return null; else return Dis'(K, (others => 'x')); end if; end;
      procedure Set (X : in out null or Dis;
      K : Integer) is begin if K < 0 then X := null;
      else X := Dis'(K, (others => 'y')); end if; end;
      function Img (X : null or Dis) return String is (if X = null then
         "null" else X.S);
   end C;
   type D is new C.R with Dynamic_Predicate => D.K < 100;
   type E is new C.Dis;
   package Q is type D2 is new D with Dynamic_Predicate => D2.K /= 50;
   type D3 is new C.R; end Q;
   subtype OD is null or D; subtype OD2 is null or Q.D2;
   subtype OD3 is null or Q.D3;
   type Nest is record O : null or D; P : null or Q.D2; A : aliased OD3;
   end record;
   procedure Try (N : String; P : access procedure) is
   begin
      P.all; Put_Line (N & " ok");
   exception when Constraint_Error => Put_Line (N & " CE");
     when Program_Error => Put_Line (N & " PE");
     when Ada.Assertions.Assertion_Error => Put_Line (N & " AE");
   end;
   procedure Main is
      N : null or Nest := Nest'(others => <>);
      type AP is access OD;
      procedure Free is new Ada.Unchecked_Deallocation (OD, AP);
      P : AP := new OD'(Get (4));
      X : null or E;
      G : null or D := (if Many > 1000 then null else Get (8));
      procedure S1 is begin Fail (N.O, 5); end;
      procedure S2 is begin Fail (N.O, 500); end;
      procedure S3 is begin Set (N.O, 500); end;
      procedure S4 is begin Out_It (N.O, 500); end;
      procedure S7 is begin Q.Set (N.P, 50); end;
      procedure S8 is begin N.P := Q.Id (Q.Get (50)); end;
      procedure S12 is Z : OD renames Get (-3); W : OD renames Get (3);
      begin Put_Line (Img (Z) & Img (W)); end;
      procedure S13 is begin if D'(Get (5)).K = 5 and then OD'(Get (-1)) =
         null then Put_Line ("fine"); end if; end;
      function Ret return null or D is begin return R : OD := Get (3) do Set
         (R, 9); end return; end;
      procedure S15 is begin Put_Line (Img (Ret) & Img (Id (Ret)) & Img (Id
         (Id (Ret)))); end;
      procedure S16 is Z : Nest := (O => Get (3), P => Q.Get (4), A => Q.Get
         (5)); begin Put_Line (Img (Z.O) & Q.Img (Z.P) & Q.Img (Z.A)); end;
      procedure S17 is begin Set (P.all, 44); Put_Line (Img (P.all));
      P.all := Get (-1);  Put_Line (Img (P.all)); end;
      procedure S18 is begin N.P := Q.D2 (D'(Get (50))); end;
      procedure S19 is Z : null or C.R := C.R (D'(Get (50)));
      begin Put_Line (C.Img (Z)); Z := null;
      Put_Line (Img (D (C.R'(C.Get (3))))); end;
      procedure S20 is begin for I in 1 .. 5 loop Set (G, I);
      exit when Img (D'(Get (I))) = " 3"; end loop; Put_Line (Img (G)); end;
      procedure S21 is begin N := null; Set (N.O, 3); end;
   begin
      Try ("1", S1'Access); Put_Line (Img (N.O)); Try ("2", S2'Access);
      N.O := null; Try ("3", S3'Access);  N.O := null; Try ("4", S4'Access);
      N.O := null;
       N.P := null;   Try ("7", S7'Access); N.P := null;
       Try ("8", S8'Access); Put_Line (Q.Img (N.P));
            Try ("12", S12'Access);
      Try ("13", S13'Access);   Try ("15", S15'Access); Try ("16", S16'Access);
      Try ("17", S17'Access); Try ("18", S18'Access); Try ("19", S19'Access);
      Try ("20", S20'Access); Try ("21", S21'Access);
      Set (X, 5); Put_Line (Img (X)); X := Get (2); Put_Line (Img (X));
      X := Get (-2); Put_Line (Img (X)); Free (P);
   end Main;
begin
   Main;
end Opt_Inherit_Boxed_2;
