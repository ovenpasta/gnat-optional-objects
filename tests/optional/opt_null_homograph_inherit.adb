--  Class-wide aspects, invariants and default initial conditions of a parent
--  type are analyzed again for the derived type, where a function that differs
--  only by a null inclusion is visible: no error, the names have been resolved
--  where the aspects are written.

--  TEST: run -gnatX0 -gnata -gnatws
--  WITH: support/opt_null_homograph_i.ads support/opt_null_homograph_i.adb
--  VALGRIND
--  OUTPUT: other unit: 2 1 TRUE
--  OUTPUT: same unit: 2 1 TRUE
--  OUTPUT: checked: TRUE TRUE
--  TEST: run -gnatX0 -gnatws -O2 -gnatN
--  WITH: support/opt_null_homograph_i.ads support/opt_null_homograph_i.adb
--  OUTPUT: other unit: 2 1 TRUE
--  OUTPUT: same unit: 2 1 TRUE
--  OUTPUT: checked: FALSE FALSE

with Ada.Text_IO;      use Ada.Text_IO;
with Opt_Null_Homograph_I;
procedure Opt_Null_Homograph_Inherit is
   package I renames Opt_Null_Homograph_I;

   function Img (B : Boolean) return String is (' ' & B'Image);

   --  Declared before Local, but use-visible only in Same_Unit

   package Homographs is
      function "<" (L, R : null or I.T) return Boolean is (False);
      function F (X : null or I.R) return Boolean is (False);
   end Homographs;

   package Local is
      use I;
      type Cond is tagged record
         X : T (1 .. 2) := (1, 2);
         V : R := (A => 1);
      end record;
      function Q (Y : Cond) return Integer is (1)
        with Pre'Class  => Y.X < T2 and then F (Y.V),
             Post'Class => Q'Result > 0 and then Y.X < T2;

      type Inv is tagged private
        with Type_Invariant'Class => Value (Inv) < T2;
      function Value (X : Inv) return T;

      type Dic is tagged private
        with Default_Initial_Condition => Value (Dic) < T2;
      function Value (X : Dic) return T;

      function D (B : Boolean := T2 < T2) return Boolean is (not B);
   private
      type Inv is tagged record
         C : T (1 .. 2) := (1, 2);
      end record;
      type Dic is tagged record
         C : T (1 .. 2) := (1, 2);
      end record;
      function Value (X : Inv) return T is (X.C);
      function Value (X : Dic) return T is (X.C);
   end Local;

   package Other_Unit is
      function "<" (L, R : null or I.T) return Boolean is (False);
      function F (X : null or I.R) return Boolean is (False);

      type N is new I.Cond with null record;
      function Q (Y : N) return Integer is (2);
      type N2 is new I.Inv with null record;
      type N3 is new I.Dic with null record;
   end Other_Unit;

   package Same_Unit is
      use Homographs, I;

      type N is new Local.Cond with null record;
      function Q (Y : N) return Integer is (2);
      type N2 is new Local.Inv with null record;
      type N3 is new Local.Dic with null record;
      function D return Boolean is (Local.D);
   end Same_Unit;

   Pre, Inv : Boolean := False;
begin
   declare
      X  : Other_Unit.N;
      X2 : Other_Unit.N2;
      X3 : Other_Unit.N3;
   begin
      X2.Set (0);
      Put_Line ("other unit:" & Integer'Image (X.Q)
                & Integer'Image (I.Cond (X).Q) & Img (I.D));
   end;

   declare
      X  : Same_Unit.N;
      X2 : Same_Unit.N2;
      X3 : Same_Unit.N3;
   begin
      Put_Line ("same unit:" & Integer'Image (X.Q)
                & Integer'Image (Local.Cond (X).Q) & Img (Same_Unit.D));
   end;

   --  The predefined "<" is the one that is called

   declare
      X : Other_Unit.N;
   begin
      X.X := (9, 9);
      if X.Q = 0 then
         null;
      end if;
   exception
      when others => Pre := True;
   end;

   declare
      X : Other_Unit.N2;
   begin
      X.Set (9);
   exception
      when others => Inv := True;
   end;

   Put_Line ("checked:" & Img (Pre) & Img (Inv));
end Opt_Null_Homograph_Inherit;
