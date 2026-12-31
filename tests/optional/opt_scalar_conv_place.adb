--  Conversions between optional scalars in various places: the operand and
--  the predicate of the target are evaluated once

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Assertions; use Ada.Assertions;
procedure Opt_Scalar_Conv_Place is
   pragma Assertion_Policy (Check);
   type Tn is new Integer;
   type Fx is delta 0.25 range -10.0 .. 10.0;
   type Md is mod 256;
   Pc : Natural := 0;
   function Ev (I : Tn) return Boolean is begin Pc := Pc + 1; return I mod 2 = 0; end Ev;
   subtype Even is Tn with Dynamic_Predicate => Ev (Even);
   subtype OI is null or Integer;
   subtype OF1 is null or Float;
   subtype Otn is null or Tn;
   subtype OE is null or Even;
   subtype ON is null or Natural;
   subtype OM is null or Md;
   subtype OX is null or Fx;
   Cnt, Bad : Natural := 0;
   function Fi (Z : OI) return OI is begin Cnt := Cnt + 1; return Z; end Fi;
   function Yes return Boolean is (Cnt >= 0);
   procedure Chk (S : String; B : Boolean) is begin if not B then Bad := Bad + 1; Put_Line ("BAD " & S); end if; end Chk;
   X : OI := 4; Y : OE; F : OF1; M : OM;
   Vx : OI := 7 with Volatile;
   type R is record A : Integer := 1; C : OF1 := OF1 (Fi (4)); D : OE := OE (Fi (4)); E : OE := OE (Integer'(6)); end record;
   type Rx is record C : OI; end record;
   type Ar is array (1 .. 3) of OI;
   subtype OR1 is null or Rx;
   B : OR1 := (C => 9); Aa : Ar := (1, null, 3);
   function Ix return Integer is begin Cnt := Cnt + 1; return 2; end Ix;
   procedure Io (Z : in out OF1) is begin Z := (if Z = null then 1.4 else null); end Io;
   function Ovl return OI is (5);
   generic type G (<>) is private; package Gp is
      function T (Z : OI) return OF1; function T2 (Z : OI) return Float; function T3 (Z : Integer) return OF1;
      function T4 (Z : OI) return OF1 is (OF1 (Z)); function T5 return OF1 is (OF1 (Integer'(3) + 4));
      function T6 return OF1;
   end Gp;
   package body Gp is
      function T (Z : OI) return OF1 is begin return OF1 (Z); end T;
      function T2 (Z : OI) return Float is (Float (Z)); function T3 (Z : Integer) return OF1 is begin return OF1 (Z * 2); end T3;
      function T6 return OF1 is (OF1 (Ovl));
   end Gp;
   package Ip is new Gp (String);
   procedure Df (Z : OF1 := OF1 (Fi (8)); W : OE := OE (Fi (8))) is begin Chk ("df", Z = 8.0 and then W = 8); end Df;
   package Tk is type Tg is tagged null record; procedure Dp (T : Tg; Z : in out OF1); type Tg2 is new Tg with null record; end Tk; use Tk;
   package body Tk is    procedure Dp (T : Tg; Z : in out OF1) is begin Z := 2.6; end Dp; end Tk;
   protected Pr is procedure P (Z : in out OF1); entry E (Z : OF1); end Pr;
   protected body Pr is procedure P (Z : in out OF1) is begin Io (Z); end P; entry E (Z : OF1) when True is begin F := Z; end E; end Pr;
   K : constant OF1 := OF1 (OI'(3));
   K2 : constant OI := OI (3.5);
   procedure Raises (S : String; P : access procedure) is begin P.all; Chk (S & " noexc", False); exception when Constraint_Error | Assertion_Error => null; end Raises;
begin
   Y := OE (X); Chk ("a", Y = 4 and then Pc = 1);
   Pc := 0; Y := OE (Integer'(8)); Chk ("b", Y = 8 and then Pc = 1);
   Pc := 0; Y := OE (Fi (null)); Chk ("c", Y = null and then Pc = 0 and then Cnt = 1);
   Pc := 0; declare V : Even := Even (X); begin Chk ("d", V = 4); Chk ("d1" & Pc'Image, Pc = 1); end;
   X := 3;
   --  A null operand, a value outside of S2, or one without its predicate

   declare procedure P1 is begin Y := OE (X); end; procedure P2 is begin Y := OE (3); end; procedure P3 is Z : Even := Even (X); begin null; end;
     procedure P4 is begin M := OM (Integer (-Tn (X))); end; procedure P5 is begin F := null; X := Integer (F); end;
   begin Raises ("r1", P1'Access); Raises ("r2", P2'Access); Raises ("r3", P3'Access); Raises ("r4", P4'Access); Raises ("r5", P5'Access); end;
   Cnt := 0; Aa (Ix) := OI (F); Io (OF1 (Aa (Ix))); Chk ("ix", Cnt = 2 and then Aa (2) = 1);
   Cnt := 0; F := OF1 (Vx); Chk ("vol", F = 7.0);
   F := OF1 (B.C); Chk ("box", F = 9.0); Io (OF1 (B.C)); Chk ("box2", B.C = null); Io (OF1 (B.C)); Chk ("box3", B.C = 1);
   F := OF1 (if Yes then X else OI (F)); Chk ("if", F = 3.0);
   F := OF1 (if Yes then 5 else X); Chk ("if2", F = 5.0);
   F := (if Yes then OF1 (X) else null); Chk ("if3", F = 3.0);
   F := OF1 (case Yes is when True => Fi (6), when False => X); Chk ("case", F = 6.0);
   Chk ("ovl", Integer (Ovl) = 5 and then OF1 (Ovl) = 5.0);
   Chk ("gen", Ip.T (3) = 3.0 and then Ip.T2 (3) = 3.0 and then Ip.T3 (3) = 6.0 and then Ip.T4 (3) = 3.0 and then Ip.T5 = 7.0 and then Ip.T (null) = null and then Ip.T6 = 5.0);
   Cnt := 0; Df; Chk ("dfc", Cnt = 2);
   Cnt := 0; declare Q : R; begin Chk ("rec", Q.C = 4.0 and then Q.D = 4 and then Q.E = 6); end; Chk ("rec2", Cnt = 2 and then Yes);
   declare T : Tg2; begin X := 1; Dp (Tg'Class (T), OF1 (X)); Chk ("disp", X = 3); end;
   X := 1; Pr.P (OF1 (X)); Chk ("prot", X = null); Pr.P (OF1 (X)); Chk ("prot2", X = 1); Pr.E (OF1 (X)); Chk ("ent", F = 1.0);
   Chk ("k", K = 3.0 and then K2 = 4);
   Chk ("quant", (for all I in 1 .. 3 => OF1 (Aa (I)) /= null)); Chk ("sc", X /= null and then Float (X) = 1.0);
   Cnt := 0; while Cnt < 3 and then OF1 (Fi (3)) = 3.0 loop null; end loop; Chk ("while", Cnt = 3);
   Chk ("agg", R'(1, OF1 (X), null, OE (Fi (2))).E = 2);
   Chk ("arr", Ar'(for I in 1 .. 3 => OI (K)) (3) = 3);
   Chk ("mem", OF1 (X) in OF1); 
   Chk ("qual", OF1'(OF1 (X)) = 1.0 and then OF1 (OI'(X)) = 1.0 and then OI (OM (X)) = 1);
   F := OF1 (OX (OI'(4)));  Chk ("fx", F = 4.0);
   Put_Line ("done" & Bad'Image);
end Opt_Scalar_Conv_Place;

--  TEST: run -gnatX0 -gnata -gnatws
--  OUTPUT: done 0

--  TEST: run -gnatX0 -gnatws -gnata -O2 -gnatn
--  OUTPUT: done 0

--  TEST: run -gnatX0 -gnatws -gnata -O2 -gnatN
--  OUTPUT: done 0

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata -O1
--  OUTPUT: done 0
