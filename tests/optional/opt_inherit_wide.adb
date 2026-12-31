--  A derived type with values that its parent type does not have (type D is
--  new T'Base): the value of an optional object passed to an inherited
--  subprogram is checked against the subtype of the parameter of the parent,
--  for all the classes of scalar types, modes and defaults.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: W CE
--  OUTPUT: WR CE
--  OUTPUT: WR io CE
--  OUTPUT: WR out ok
--  OUTPUT: W2 CE
--  OUTPUT: op io WN ok
--  OUTPUT: ops ios op SW ok
--  OUTPUT: SWB CE
--  OUTPUT: SWB io CE
--  OUTPUT: WD CE
--  OUTPUT: WD io CE
--  OUTPUT: WX CE
--  OUTPUT: WX io CE
--  OUTPUT: WE CE
--  OUTPUT: WE io CE
--  OUTPUT: op WM CE
--  OUTPUT: vol CE
--  OUTPUT: vol io CE
--  OUTPUT: default CE
--  OUTPUT: elem io CE
--  OUTPUT: if CE
--  OUTPUT: lit CE
--  OUTPUT: nest CE
--  OUTPUT: op io op null ok

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: W CE
--  OUTPUT: WR CE
--  OUTPUT: WR io CE
--  OUTPUT: WR out ok
--  OUTPUT: W2 CE
--  OUTPUT: op io WN ok
--  OUTPUT: ops ios op SW ok
--  OUTPUT: SWB CE
--  OUTPUT: SWB io CE
--  OUTPUT: WD CE
--  OUTPUT: WD io CE
--  OUTPUT: WX CE
--  OUTPUT: WX io CE
--  OUTPUT: WE CE
--  OUTPUT: WE io CE
--  OUTPUT: op WM CE
--  OUTPUT: vol CE
--  OUTPUT: vol io CE
--  OUTPUT: default CE
--  OUTPUT: elem io CE
--  OUTPUT: if CE
--  OUTPUT: lit CE
--  OUTPUT: nest CE
--  OUTPUT: op io op null ok

--  TEST: run -gnatX0 -gnatVa -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: W CE
--  OUTPUT: WR CE
--  OUTPUT: WR io CE
--  OUTPUT: WR out ok
--  OUTPUT: W2 CE
--  OUTPUT: op io WN ok
--  OUTPUT: ops ios op SW ok
--  OUTPUT: SWB CE
--  OUTPUT: SWB io CE
--  OUTPUT: WD CE
--  OUTPUT: WD io CE
--  OUTPUT: WX CE
--  OUTPUT: WX io CE
--  OUTPUT: WE CE
--  OUTPUT: WE io CE
--  OUTPUT: op WM CE
--  OUTPUT: vol CE
--  OUTPUT: vol io CE
--  OUTPUT: default CE
--  OUTPUT: elem io CE
--  OUTPUT: if CE
--  OUTPUT: lit CE
--  OUTPUT: nest CE
--  OUTPUT: op io op null ok

--  TEST: run -gnatX0 -O3 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: W CE
--  OUTPUT: WR CE
--  OUTPUT: WR io CE
--  OUTPUT: WR out ok
--  OUTPUT: W2 CE
--  OUTPUT: op io WN ok
--  OUTPUT: ops ios op SW ok
--  OUTPUT: SWB CE
--  OUTPUT: SWB io CE
--  OUTPUT: WD CE
--  OUTPUT: WD io CE
--  OUTPUT: WX CE
--  OUTPUT: WX io CE
--  OUTPUT: WE CE
--  OUTPUT: WE io CE
--  OUTPUT: op WM CE
--  OUTPUT: vol CE
--  OUTPUT: vol io CE
--  OUTPUT: default CE
--  OUTPUT: elem io CE
--  OUTPUT: if CE
--  OUTPUT: lit CE
--  OUTPUT: nest CE
--  OUTPUT: op io op null ok

with Ada.Text_IO; use Ada.Text_IO; with Ada.Assertions;
procedure Opt_Inherit_Wide is
   function Dyn (X : Integer) return Integer is (X);
   package P is
      type T is range 1 .. 10; subtype S is T range 2 .. 4;
      type Dt is new Integer range Dyn (1) .. Dyn (10);
      type M is mod 16; subtype Ms is M range 1 .. 7;
      type Fx is delta 0.5 range 0.0 .. 10.0;
      type E is (A, B, C, D); subtype Es is E range B .. C; type Em is new Es;
      procedure Op (X : null or T); procedure Io (X : in out null or T);
      procedure Ou (X : out null or T);
      procedure Ops (X : null or S); procedure Ios (X : in out null or S);
      procedure Op (X : null or Dt); procedure Io (X : in out null or Dt);
      procedure Ops (X : null or Ms); procedure Op (X : null or M);
      procedure Op (X : null or Fx); procedure Io (X : in out null or Fx);
      procedure Op (X : null or Em); procedure Io (X : in out null or Em);
      function Bad return null or T is (9);
      procedure Dfl (Z : Integer; X : null or S := Bad);
      function Two (X, Y : null or T) return null or T;
   end P;
   package body P is
      procedure Op (X : null or T) is begin Put ("op "); end;
      procedure Io (X : in out null or T) is begin Put ("io "); end;
      procedure Ou (X : out null or T) is begin X := 7; end;
      procedure Ops (X : null or S) is begin Put ("ops "); end;
      procedure Ios (X : in out null or S) is begin Put ("ios "); end;
      procedure Op (X : null or Dt) is begin Put ("op "); end;
      procedure Io (X : in out null or Dt) is begin Put ("io "); end;
      procedure Ops (X : null or Ms) is begin Put ("ops "); end;
      procedure Op (X : null or M) is begin Put ("op "); end;
      procedure Op (X : null or Fx) is begin Put ("op "); end;
      procedure Io (X : in out null or Fx) is begin Put ("io "); end;
      procedure Op (X : null or Em) is begin Put ("op "); end;
      procedure Io (X : in out null or Em) is begin Put ("io "); end;
      procedure Dfl (Z : Integer;
      X : null or S := Bad) is begin Put ("dfl "); end;
      function Two (X, Y : null or T) return null or T is (if X = null then Y
         else X);
   end P;
   use type P.T;
   type W is new P.T'Base; type WR is new P.T'Base range -5 .. 20;
   type W2 is new WR'Base; type WN is new WR range 2 .. 3; type SW is new P.S;
   type SWB is new P.S'Base range 1 .. 8; type WD is new P.Dt'Base;
   type WX is new P.Fx'Base; type WE is new P.Em'Base; type WM is new P.M;
   X : null or W := 50; Xr : null or WR := 15; X2 : null or W2 := 15;
   Xn : null or WN := 3; Sx : null or SW := 3; Sb : null or SWB := 6;
   Xd : null or WD := 11; Xx : null or WX := 11.0; Xe : null or WE := D;
   Xm : null or WM := 9; Vx : null or WR := 15 with Volatile;
   type Ar is array (1 .. 2) of null or WR; Ax : Ar := (15, 5);
   I : Integer := 1;
   generic with procedure X; procedure Try (S : String);
   procedure Try (S : String) is begin X; Put_Line (S & " ok");
   exception when Constraint_Error => Put_Line (S & " CE");
     when Ada.Assertions.Assertion_Error => Put_Line (S & " AE"); end;
   procedure A1 is begin Op (X); end; procedure T1 is new Try (A1);
   procedure A2 is begin Op (Xr); end; procedure T2 is new Try (A2);
   procedure A3 is begin Io (Xr); end; procedure T3 is new Try (A3);
   procedure A4 is begin Ou (Xr); end; procedure T4 is new Try (A4);
   procedure A5 is begin Op (X2); end; procedure T5 is new Try (A5);
   procedure A6 is begin Op (Xn); Io (Xn); end; procedure T6 is new Try (A6);
   procedure A7 is begin Ops (Sx); Ios (Sx); Op (Sx); end;
   procedure T7 is new Try (A7);
   procedure A8 is begin Ops (Sb); end; procedure T8 is new Try (A8);
   procedure A9 is begin Ios (Sb); end; procedure T9 is new Try (A9);
   procedure B1 is begin Op (Xd); end; procedure U1 is new Try (B1);
   procedure B2 is begin Io (Xd); end; procedure U2 is new Try (B2);
   procedure B3 is begin Op (Xx); end; procedure U3 is new Try (B3);
   procedure B4 is begin Io (Xx); end; procedure U4 is new Try (B4);
   procedure B5 is begin Op (Xe); end; procedure U5 is new Try (B5);
   procedure B6 is begin Io (Xe); end; procedure U6 is new Try (B6);
   procedure B7 is begin Op (Xm); Ops (Xm); end; procedure U7 is new Try (B7);
   procedure B8 is begin Op (Vx); end; procedure U8 is new Try (B8);
   procedure B9 is begin Io (Vx); end; procedure U9 is new Try (B9);
   procedure C1 is begin Io (Ax (I)); end; procedure V1 is new Try (C1);
   package N is type DW is new P.T; end N;
   procedure C2 is begin N.Dfl (1); end; procedure V2 is new Try (C2);
   procedure C3 is begin Op (if I = 1 then Xr else null); end;
   procedure V3 is new Try (C3);
   procedure C4 is begin Op (WR'(15)); end; procedure V4 is new Try (C4);
   procedure C5 is begin Op (Two (null, Xr)); end;
   procedure V5 is new Try (C5);
   procedure C7 is Z : null or WR; begin Op (Z); Io (Z); Z := Two (Z, 4);
   Op (WR'(Z)); end; procedure V7 is new Try (C7);
begin
   T1 ("W"); T2 ("WR"); T3 ("WR io"); T4 ("WR out"); X2 := 15; T5 ("W2");
   T6 ("WN"); T7 ("SW"); T8 ("SWB"); T9 ("SWB io");
   U1 ("WD"); U2 ("WD io"); U3 ("WX"); U4 ("WX io"); U5 ("WE"); U6 ("WE io");
   U7 ("WM"); U8 ("vol"); U9 ("vol io");
   V2 ("default"); Xr := 15; V1 ("elem io"); V3 ("if"); V4 ("lit");
   V5 ("nest"); V7 ("null");
end Opt_Inherit_Wide;
