--  An operator hides those of outer declarations, those inherited by a
--  derived type and those of use clauses that have the same profile apart
--  from null, in names as in expressions, whichever of them includes null
--  (8.3, 8.4).

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: done

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Op_Nearer is
   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;

   type K is range -100 .. 100;
   type R is record
      X : Integer;
   end record;

   generic
      type T is range <>;
      with function "+" (L, R : T) return T is <>;
   package G is
      function S (A, B : T) return T is (A + B);
   end G;

   --  Outer operators with null

   function "+" (L, R : null or K) return null or K is (22);
   function "<" (L, R : null or K) return Boolean is (True);
   function "&" (L, Q : null or R) return null or R is ((X => 22));

   generic
      with function "+" (L, R : null or K) return null or K is <>;
   package GN is
      function S (A, B : K) return K is (A + B);
   end GN;

   --  Outer operators without null

   function "-" (L, R : K) return K is (22);

   procedure Nested is
      function "+" (L, R : K) return K is (21);
      function "<" (L, R : K) return Boolean is (False);
      function "&" (L, Q : R) return R is (X => 21);
      function "-" (L, R : null or K) return null or K is (21);

      package I1 is new G (K);
      package I2 is new G (K, "+");
      function R1 (L, R : K) return K renames "+";
      function R2 (L, R : K) return Boolean renames "<";
      function R3 (L, Q : R) return R renames "&";
      function R4 (L, R : null or K) return null or K renames "-";
      package I3 is new GN ("-");
      A : K := 1;
      C : R := (X => 1);
      Z : K;
   begin
      Check ("nested <>", I1.S (1, 2) = 21);
      Check ("nested actual", I2.S (1, 2) = 21);
      Check ("nested renaming", R1 (1, 2) = 21 and then not R2 (1, 2)
             and then R3 (C, C).X = 21);
      Z := R4 (1, 2);
      Check ("nested renaming with null", Z = 21);
      Check ("nested actual with null", I3.S (1, 2) = 21);
      Z := "-" (A, A);
      Check ("nested call", Z = 21 and then "+" (A, A) = 21);
   end Nested;

   package P is
      type T is range -100 .. 100;
      function "+" (L, R : null or T) return null or T is (22);
      function "-" (L, R : T) return T is (22);
   end P;

   package P2 is
      type D is new P.T;
      function "+" (L, R : D) return D is (21);
      function "-" (L, R : null or D) return null or D is (21);
      package I is new G (D);
      function Ren (L, R : D) return D renames "+";
      function Ren2 (L, R : null or D) return null or D renames "-";
      X : D := 1;
      Y : D := X + X;
   end P2;

   procedure Derived is
      use P2;
      package I is new G (D);
      function Ren (L, R : D) return D renames "+";
      function Ren2 (L, R : null or D) return null or D renames P2."-";
      A : D := 1;
      Z : D;
   begin
      Check ("derived", P2.I.S (1, 2) = 21 and then P2.Ren (1, 2) = 21
             and then P2.Y = 21);
      Z := P2.Ren2 (1, 2);
      Check ("derived, with null", Z = 21);
      Check ("derived, use", I.S (1, 2) = 21 and then Ren (1, 2) = 21);
      Z := Ren2 (1, 2);
      Check ("derived, use, with null", Z = 21);
      Z := "+" (A, A);
      Check ("derived, call of +", Z = 21);
      Z := "-" (A, A);
      Check ("derived, call of -", Z = 21);
      Z := P2."-" (A, A);
      Check ("derived, expanded name", Z = 21);
   end Derived;

   package U is
      function "&" (L, Q : R) return R is ((X => 23));
   end U;

   procedure Used is
      use U;
      A : R := (X => 1);
   begin
      A := A & A;
      Check ("directly visible and use-visible", A.X = 22);
   end Used;
begin
   Nested;
   Derived;
   Used;
   Put_Line ("done");
end Opt_Op_Nearer;
