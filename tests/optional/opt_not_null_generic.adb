--  "not null S" and "S range A .. B" in generic units: S keeps its meaning in
--  the instances, whether it is declared in the generic unit or not

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Not_Null_Generic_P;

procedure Opt_Not_Null_Generic is
   package P renames Opt_Not_Null_Generic_P;
   use type P.Score;

   --  Not visible in the instances' templates: names must not be captured

   type Opt_Good is new Boolean;
   type Good is new Character;

   package C is new P.Counter (7);
   package L is new P.Local (9);
   use type L.Base;
   package N is new L.Nested;
   package M is new P.Mixed;
   function Inc (X : P.Good) return P.Good is (X + 1);
   function Tw is new P.Twice (Inc);
   function Tn is new P.Twice (C.Next);

   Nul  : P.Opt_Score;
   Neg  : P.Opt_Score := -1;
   Big  : P.Opt_Score := 60;
   R    : C.Rec;
   V    : C.Vec := (1, 2);
   Lv   : L.Vec := (1, 2);
   I    : L.Base;
   Ol   : null or L.Base := 50;
   Oi   : null or Integer := 50;
   G    : P.Good;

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

   procedure T1 is
   begin
      G := C.Next (Nul);
   end T1;
   procedure T2 is
   begin
      G := C.Next (Neg);
   end T2;
   procedure T3 is
   begin
      G := C.Next (99);
   end T3;
   procedure T4 is
   begin
      G := C.Next (100);
   end T4;
   procedure T5 is
   begin
      Nul := C.Keep (Nul);
   end T5;
   procedure T6 is
   begin
      Nul := C.Keep (Big);
   end T6;
   procedure T7 is
   begin
      C.Low := Nul;
   end T7;
   procedure T8 is
   begin
      C.Low := Big;
   end T8;
   procedure T9 is
   begin
      C.Last := Nul;
   end T9;
   procedure T10 is
   begin
      C.Last := Big;
   end T10;
   procedure T11 is
   begin
      R.A := Nul;
   end T11;
   procedure T12 is
   begin
      R.B := Nul;
   end T12;
   procedure T13 is
   begin
      R.B := Big;
   end T13;
   procedure T14 is
   begin
      R.C := Big;
   end T14;
   procedure T15 is
   begin
      V (1) := Nul;
   end T15;
   procedure T16 is
   begin
      Lv (1) := Ol;
   end T16;
   procedure T17 is
   begin
      I := L.Value (null, 10);
   end T17;
   procedure T18 is
   begin
      I := L.Value (null, 9);
   end T18;
   procedure T19 is
   begin
      I := L.Value (Ol, 9);
   end T19;
   procedure T20 is
   begin
      N.N := Ol;
   end T20;
   procedure T21 is
   begin
      N.R := 9;
   end T21;
   procedure T22 is
   begin
      M.Set (Oi);
   end T22;
   procedure T23 is
   begin
      M.Set (4);
   end T23;
   procedure T24 is
   begin
      Oi := null;
   end T24;
   procedure T25 is
   begin
      M.Set (Oi);
   end T25;
   procedure T26 is
   begin
      G := Tw (Nul);
   end T26;
   procedure T27 is
   begin
      G := Tw (100);
   end T27;
   procedure T28 is
   begin
      G := Tn (3);
   end T28;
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
begin
   Check ("init", C.Low = 7 and then C.Last = null and then R.A = 1
                  and then R.B = null and then R.C = 2 and then N.N = 3
                  and then N.R = 4 and then M.X = 5 and then M.Y = null);
   X1 ("1", True);
   X2 ("2", True);
   X3 ("3", False);
   X4 ("4", True);
   X5 ("5", False);
   X6 ("6", True);
   X7 ("7", True);
   X8 ("8", False);
   X9 ("9", False);
   X10 ("10", True);
   X11 ("11", True);
   X12 ("12", False);
   X13 ("13", True);
   X14 ("14", True);
   X15 ("15", True);
   X16 ("16", True);
   X17 ("17", True);
   X18 ("18", False);
   X19 ("19", True);
   X20 ("20", True);
   X21 ("21", False);
   X22 ("22", True);
   X23 ("23", False);
   X24 ("24", False);
   X25 ("25", True);
   X26 ("26", True);
   X27 ("27", True);
   X28 ("28", False);
   Check ("end", C.Low = 60 and then C.Last = null and then G = 5
                 and then I = 9 and then M.X = 4 and then M.Y = 4);
   Put_Line ("done");
end Opt_Not_Null_Generic;

--  TEST: run -gnatX0 -gnatws
--  WITH: support/opt_not_null_generic_p.ads support/opt_not_null_generic_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -O2 -gnatn
--  WITH: support/opt_not_null_generic_p.ads support/opt_not_null_generic_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata
--  WITH: support/opt_not_null_generic_p.ads support/opt_not_null_generic_p.adb
--  OUTPUT: done
