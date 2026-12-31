--  Checks of the values of null or S, S a scalar subtype, where the value
--  takes the subtype

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Sub_Check is
   subtype Opt_Nat is null or Natural;
   type Rec is record C : null or Positive := 3; D : null or Integer range 1 .. 10; end record;
   type Arr is array (1 .. 3) of null or Natural;
   type Acc is access Opt_Nat;
   function Id (X : Integer) return Integer is (X);
   function F (X : null or Integer) return null or Natural is (X);
   function G (X : null or Integer) return null or Natural is
   begin return R : Opt_Nat do R := X; end return; end G;
   procedure P (X : null or Natural) is begin Put_Line ("P " & Boolean'Image (X = null)); end P;
   procedure Q (X : in out null or Integer; V : Integer) is begin X := V; end Q;
   procedure O (X : out null or Integer; V : Integer) is begin X := V; end O;
   procedure IO (X : in out null or Natural) is begin X := null; end IO;
   Neg : null or Integer := Id (-5);
   Pos : null or Integer := Id (5);
   Nul : null or Integer;
   N   : null or Natural := 7;
   R   : Rec;
   A   : Arr;
   Ac  : Acc;
   Zero : null or Integer := 0;
   procedure Check (S : String; B : Boolean) is begin if not B then Put_Line ("FAIL " & S); end if; end Check;
   generic with procedure T; procedure Try (S : String; Raises : Boolean);
   procedure Try (S : String; Raises : Boolean) is
   begin T; if Raises then Put_Line ("FAIL no exc " & S); end if;
   exception when Constraint_Error => if not Raises then Put_Line ("FAIL exc " & S); end if; end Try;
   procedure T1 is begin N := Neg; end; procedure X1 is new Try (T1);
   procedure T2 is begin N := Pos; end; procedure X2 is new Try (T2);
   procedure T3 is begin N := Nul; end; procedure X3 is new Try (T3);
   procedure T4 is begin P (Neg); end; procedure X4 is new Try (T4);
   procedure T5 is begin P (Pos); P (Nul); end; procedure X5 is new Try (T5);
   procedure T6 is Z : Opt_Nat := F (Neg); begin null; end; procedure X6 is new Try (T6);
   procedure T7 is Z : Opt_Nat := G (Neg); begin null; end; procedure X7 is new Try (T7);
   procedure T8 is begin Q (N, -1); end; procedure X8 is new Try (T8);
   procedure T9 is begin O (N, -1); end; procedure X9 is new Try (T9);
   procedure T10 is begin Q (N, 1); O (N, 2); end; procedure X10 is new Try (T10);
   procedure T11 is begin R := (Zero, null); end; procedure X11 is new Try (T11);
   procedure T12 is begin R := (Pos, Pos); end; procedure X12 is new Try (T12);
   procedure T13 is begin R.D := Zero; end; procedure X13 is new Try (T13);
   procedure T14 is begin A := (1 => Pos, 2 => Neg, 3 => null); end; procedure X14 is new Try (T14);
   procedure T15 is begin A := (others => Neg); end; procedure X15 is new Try (T15);
   procedure T16 is begin A := (others => Nul); end; procedure X16 is new Try (T16);
   procedure T17 is begin Ac := new Opt_Nat'(Neg); end; procedure X17 is new Try (T17);
   procedure T18 is begin Ac := new Opt_Nat'(Pos); Ac.all := Neg; end; procedure X18 is new Try (T18);
   procedure T19 is begin IO (Neg); end; procedure X19 is new Try (T19);
   procedure T20 is begin N := (if Id (1) = 1 then Neg else null); end; procedure X20 is new Try (T20);
   procedure T21 is begin N := Id (-3); end; procedure X21 is new Try (T21);
   procedure T22 is M : Natural := Opt_Nat'(Neg); begin null; end; procedure X22 is new Try (T22);
begin
   X1 ("1", True); Check ("N", N = 7); X2 ("2", False); X3 ("3", False); X4 ("4", True); X5 ("5", False);
   X6 ("6", True); X7 ("7", True); N := 7; X8 ("8", True); Check ("N8", N = 7); X9 ("9", True); Check ("N9", N = 7);
   X10 ("10", False); Check ("N10", N = 2);
   X11 ("11", True); X12 ("12", False); X13 ("13", True); X14 ("14", True); X15 ("15", True); X16 ("16", False);
   X17 ("17", True); X18 ("18", True); X19 ("19", True); X20 ("20", True); X21 ("21", True); X22 ("22", True);
   Check ("eq", N /= -1 and then N = 2);
   Check ("in", N in Natural and then N in null | Natural);
   Put_Line ("done");
end Opt_Scalar_Sub_Check;

--  TEST: run -gnatX0
--  OUTPUT: P FALSE
--  OUTPUT: P TRUE
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -gnateV
--  OUTPUT: P FALSE
--  OUTPUT: P TRUE
--  OUTPUT: done

--  TEST: run -gnatX0 -O2 -gnatn
--  OUTPUT: P FALSE
--  OUTPUT: P TRUE
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatVa
--  OUTPUT: P FALSE
--  OUTPUT: P TRUE
--  OUTPUT: done
