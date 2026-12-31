--  "S range A .. B" (and digits), S being a subtype that includes null of a
--  scalar type, includes null and the values of S in A .. B

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Constr_Basic is
   type Color is (Red, Green, Blue, Black);
   type Real is digits 6;
   type Money is delta 0.01 digits 8;
   type Fix is delta 0.125 range -10.0 .. 10.0;
   subtype Opt_Int is null or Integer;
   subtype Opt_Nat is null or Natural;
   subtype Opt_Color is null or Color;
   subtype Opt_Real is null or Real;
   subtype Opt_Money is null or Money;
   subtype Opt_Fix is null or Fix;
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;
   subtype Opt_Even is null or Even;

   function Id (X : Integer) return Integer is (X);

   subtype One_10 is Opt_Int range 1 .. 10;
   subtype One_5 is One_10 range 1 .. 5;
   subtype Req_5 is not null One_5;
   subtype Again is null or Req_5;
   subtype Dyn is Opt_Nat range Id (2) .. Id (4);
   subtype Even_10 is Opt_Even range 1 .. 10;
   subtype Cool is Opt_Color range Green .. Blue;

   type Rec (D : Integer := 1) is record
      A : Opt_Int range 1 .. 10;
      B, B2 : Opt_Color range Green .. Blue := Green;
      case D is
         when 1 => C : Opt_Nat range 0 .. Id (3) := 2;
         when others => null;
      end case;
   end record;
   type Vec is array (1 .. 3) of Opt_Int range 1 .. 10;
   type Same_Vec is array (1 .. 3) of null or Integer range 1 .. 10;
   type Acc is access One_10;
   type Proc is access procedure (X : One_10);

   Nul   : Opt_Int;
   Five  : Opt_Int := 5;
   Fifty : Opt_Int := 50;

   procedure Check (S : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAIL " & S);
      end if;
   end Check;

   generic
      with procedure T;
   procedure Try (S : String; Raises : Boolean);
   procedure Try (S : String; Raises : Boolean) is
   begin
      T;
      if Raises then
         Put_Line ("FAIL no exception " & S);
      end if;
   exception
      when Constraint_Error =>
         if not Raises then
            Put_Line ("FAIL exception " & S);
         end if;
   end Try;

   subtype Explicit is null or Integer range 1 .. 10;
   procedure Take (X : One_10);
   procedure Take (X : Explicit) is null;
   procedure Set (X : in out One_10; V : Opt_Int) is begin X := V; end Set;
   function F (X : Opt_Int) return One_10 is (X);
   P : constant Proc := Take'Access;

   package Def is
      C : constant Opt_Int range 1 .. 10;
   private
      C : constant One_10 := null;
   end Def;

   A  : Opt_Int range 1 .. 10;
   A2 : One_5 := 5;
   Dy : Dyn;
   B  : Opt_Color range Green .. Blue := Blue;
   R  : Opt_Real range 0.0 .. 1.0 := 0.5;
   R2 : Opt_Real digits 3 range 0.0 .. 1.0;
   M  : Opt_Money digits 4 := 1.25;
   M2 : Opt_Money range 0.0 .. 2.0;
   Fx : Opt_Fix range 0.0 .. 1.0 := 0.5;
   X, Y : Opt_Int range Id (1) .. Id (10) := 3;
   E  : Even_10 := 4;
   K  : constant Opt_Int range 1 .. 10 := null;
   Rc : Rec;
   V  : Vec;
   V2 : Same_Vec := (1, null, 3);
   Ac : Acc := new One_10'(null);

   procedure T1 is
   begin
      A := Nul;
   end T1;
   procedure T2 is
   begin
      A := Five;
   end T2;
   procedure T3 is
   begin
      A := Fifty;
   end T3;
   procedure T4 is
   begin
      A := 11;
   end T4;
   procedure T5 is
   begin
      A2 := Id (6);
   end T5;
   procedure T6 is
   begin
      A2 := A;
   end T6;
   procedure T7 is
   begin
      Dy := Id (5);
   end T7;
   procedure T8 is
   begin
      Dy := 4;
   end T8;
   procedure T9 is
   begin
      Dy := null;
   end T9;
   procedure T10 is
   begin
      B := Color'Val (Id (0));
   end T10;
   procedure T11 is
   begin
      B := null;
   end T11;
   procedure T12 is
   begin
      R := 1.5;
   end T12;
   procedure T13 is
   begin
      R := null;
   end T13;
   procedure T14 is
   begin
      R2 := 2.0;
   end T14;
   procedure T15 is
   begin
      R2 := 0.25;
   end T15;
   procedure T16 is
   begin
      M := 100.0;
   end T16;
   procedure T17 is
   begin
      M := 99.99;
   end T17;
   procedure T18 is
   begin
      M2 := 2.01;
   end T18;
   procedure T19 is
   begin
      M2 := null;
   end T19;
   procedure T20 is
   begin
      Fx := 1.5;
   end T20;
   procedure T21 is
   begin
      Fx := null;
   end T21;
   procedure T22 is
   begin
      X := Fifty;
   end T22;
   procedure T23 is
   begin
      Y := Fifty;
   end T23;
   procedure T24 is
   begin
      Rc.A := Fifty;
   end T24;
   procedure T25 is
   begin
      Rc.A := Nul;
   end T25;
   procedure T26 is
   begin
      Rc.B2 := Color'Val (Id (3));
   end T26;
   procedure T27 is
   begin
      Rc.C := 4;
   end T27;
   procedure T28 is
   begin
      Rc := (1, Fifty, null, null, null);
   end T28;
   procedure T29 is
   begin
      Rc := (1, Five, null, Green, null);
   end T29;
   procedure T30 is
   begin
      V (Id (2)) := Fifty;
   end T30;
   procedure T31 is
   begin
      V := (1, Fifty, null);
   end T31;
   procedure T32 is
   begin
      V := (Nul, Five, null);
   end T32;
   procedure T33 is
   begin
      V := Vec (V2);
   end T33;
   procedure T34 is
   begin
      Take (Fifty);
   end T34;
   procedure T35 is
   begin
      Take (Nul);
   end T35;
   procedure T36 is
   begin
      P (Fifty);
   end T36;
   procedure T37 is
   begin
      Set (A, Fifty);
   end T37;
   procedure T38 is
   begin
      Set (Fifty, 1);
   end T38;
   procedure T39 is
   begin
      Set (A, 10);
   end T39;
   procedure T40 is
   begin
      A := F (Fifty);
   end T40;
   procedure T41 is
   begin
      A := F (Nul);
   end T41;
   procedure T42 is
   begin
      Ac.all := Fifty;
   end T42;
   procedure T43 is
   begin
      Ac := new One_10'(Fifty);
   end T43;
   procedure T44 is
   begin
      Ac := new One_10;
      Check ("new", Ac.all = null);
   end T44;
   procedure T45 is
      Z : Opt_Int range 1 .. 10 := Fifty;
   begin
      null;
   end T45;
   procedure T46 is
      Z : Opt_Int range 1 .. 10 := Nul;
   begin
      null;
   end T46;
   procedure T47 is
      subtype Bad is Opt_Nat range Id (-1) .. 5;
      Z : Bad;
   begin
      null;
   end T47;
   procedure T48 is
      subtype Bad is Opt_Int range 1 .. Integer (Nul);
      Z : Bad;
   begin
      null;
   end T48;
   procedure T50 is
      subtype None is Opt_Nat range 5 .. Id (-1);
      Z : None;
   begin
      null;
   end T50;
   procedure T51 is
      subtype None is Opt_Nat range 5 .. Id (-1);
      Z : None := Five;
   begin
      null;
   end T51;
   procedure T52 is
      Z : Again := Five;
   begin
      null;
   end T52;
   procedure T53 is
      Z : Again := 6;
   begin
      null;
   end T53;
   procedure T54 is
      Z : Req_5 := Nul;
   begin
      null;
   end T54;
   procedure X1 is new Try (T1);
   procedure X2 is new Try (T2);
   procedure X3 is new Try (T3);
   procedure X4 is new Try (T4);
   procedure X5 is new Try (T5);
   procedure X6 is new Try (T6);
   procedure X7 is new Try (T7);
   procedure X8 is new Try (T8);
   procedure X9 is new Try (T9);
   procedure X10 is new Try (T10);
   procedure X11 is new Try (T11);
   procedure X12 is new Try (T12);
   procedure X13 is new Try (T13);
   procedure X14 is new Try (T14);
   procedure X15 is new Try (T15);
   procedure X16 is new Try (T16);
   procedure X17 is new Try (T17);
   procedure X18 is new Try (T18);
   procedure X19 is new Try (T19);
   procedure X20 is new Try (T20);
   procedure X21 is new Try (T21);
   procedure X22 is new Try (T22);
   procedure X23 is new Try (T23);
   procedure X24 is new Try (T24);
   procedure X25 is new Try (T25);
   procedure X26 is new Try (T26);
   procedure X27 is new Try (T27);
   procedure X28 is new Try (T28);
   procedure X29 is new Try (T29);
   procedure X30 is new Try (T30);
   procedure X31 is new Try (T31);
   procedure X32 is new Try (T32);
   procedure X33 is new Try (T33);
   procedure X34 is new Try (T34);
   procedure X35 is new Try (T35);
   procedure X36 is new Try (T36);
   procedure X37 is new Try (T37);
   procedure X38 is new Try (T38);
   procedure X39 is new Try (T39);
   procedure X40 is new Try (T40);
   procedure X41 is new Try (T41);
   procedure X42 is new Try (T42);
   procedure X43 is new Try (T43);
   procedure X44 is new Try (T44);
   procedure X45 is new Try (T45);
   procedure X46 is new Try (T46);
   procedure X47 is new Try (T47);
   procedure X48 is new Try (T48);
   procedure X50 is new Try (T50);
   procedure X51 is new Try (T51);
   procedure X52 is new Try (T52);
   procedure X53 is new Try (T53);
   procedure X54 is new Try (T54);
begin
   Check ("default", A = null and then Dy = null and then K = null
                     and then Rc.A = null and then V = (1 .. 3 => null)
                     and then Def.C = null and then Ac.all = null);
   Check ("init", A2 = 5 and then B = Blue and then R = 0.5 and then M = 1.25
                  and then Fx = 0.5 and then X = 3 and then Y = 3
                  and then Rc.B = Green and then Rc.B2 = Green
                  and then Rc.C = 2);
   X1 ("1", False);
   X2 ("2", False);
   X3 ("3", True);
   X4 ("4", True);
   X5 ("5", True);
   X6 ("6", False);
   X7 ("7", True);
   X8 ("8", False);
   X9 ("9", False);
   X10 ("10", True);
   X11 ("11", False);
   X12 ("12", True);
   X13 ("13", False);
   X14 ("14", True);
   X15 ("15", False);
   X16 ("16", True);
   X17 ("17", False);
   X18 ("18", True);
   X19 ("19", False);
   X20 ("20", True);
   X21 ("21", False);
   X22 ("22", True);
   X23 ("23", True);
   X24 ("24", True);
   X25 ("25", False);
   X26 ("26", True);
   X27 ("27", True);
   X28 ("28", True);
   X29 ("29", False);
   X30 ("30", True);
   X31 ("31", True);
   X32 ("32", False);
   X33 ("33", False);
   X34 ("34", True);
   X35 ("35", False);
   X36 ("36", True);
   X37 ("37", True);
   X38 ("38", True);
   X39 ("39", False);
   X40 ("40", True);
   X41 ("41", False);
   X42 ("42", True);
   X43 ("43", True);
   X44 ("44", False);
   X45 ("45", True);
   X46 ("46", False);
   X47 ("47", True);
   X48 ("48", True);
   X50 ("50", False);
   X51 ("51", True);
   X52 ("52", False);
   X53 ("53", True);
   X54 ("54", True);
   Check ("end", A = null and then A2 = 10 / 2 and then Fifty = 50);
   Check ("in", A in One_10 and then Fifty not in One_10
                and then Five in One_5 and then Nul in One_5);
   begin
      E := 3;
      Put_Line ("FAIL predicate");
   exception
      when others => Put_Line ("predicate");
   end;
   E := null;
   begin
      E := 12;
      Put_Line ("FAIL range");
   exception
      when Constraint_Error => Put_Line ("range");
   end;
   Put_Line ("done");
end Opt_Constr_Basic;

--  TEST: run -gnatX0 -gnata -gnatws
--  OUTPUT: predicate
--  OUTPUT: range
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -gnatws -O2 -gnatn
--  OUTPUT: predicate
--  OUTPUT: range
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -gnatws -gnatVa
--  OUTPUT: predicate
--  OUTPUT: range
--  OUTPUT: done
