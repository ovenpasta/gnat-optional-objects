--  Predicate of an actual that is the value, or a part of the value, of an
--  optional object: names with indexes, calls in conditions and declarations,
--  a callee that releases the object, and scalar optionals.

--  TEST: run -gnatX0
--  VALGRIND
--  SKIP-WITH: -gnatp the null check is part of the test
--  OUTPUT: index with a call: passed, checks 2
--  OUTPUT: evaluated 1 2
--  OUTPUT: index changed by the callee: passed, checks 2
--  OUTPUT:  3 1
--  OUTPUT: if: passed, checks 2
--  OUTPUT: loops 3
--  OUTPUT: while: passed, checks 8
--  OUTPUT: value 7
--  OUTPUT: declaration: passed, checks 2
--  OUTPUT: declaration, invalid: failed, checks 2
--  OUTPUT: released by the callee: Program_Error, checks 1
--  OUTPUT: FALSE
--  OUTPUT: null: Constraint_Error, checks 0
--  OUTPUT: even: passed, checks 1
--  OUTPUT: odd: failed, checks 1
--  OUTPUT: out odd: failed, checks 1
--  OUTPUT: small: passed, checks 0
--  OUTPUT: large: failed, checks 0
--  OUTPUT: even part: passed, checks 2
--  OUTPUT: odd part: failed, checks 1

--  TEST: run -gnatX0 -O2
--  SKIP-WITH: -gnatp the null check is part of the test
--  OUTPUT: index with a call: passed, checks 2
--  OUTPUT: evaluated 1 2
--  OUTPUT: index changed by the callee: passed, checks 2
--  OUTPUT:  3 1
--  OUTPUT: if: passed, checks 2
--  OUTPUT: loops 3
--  OUTPUT: while: passed, checks 8
--  OUTPUT: value 7
--  OUTPUT: declaration: passed, checks 2
--  OUTPUT: declaration, invalid: failed, checks 2
--  OUTPUT: released by the callee: Program_Error, checks 1
--  OUTPUT: FALSE
--  OUTPUT: null: Constraint_Error, checks 0
--  OUTPUT: even: passed, checks 1
--  OUTPUT: odd: failed, checks 1
--  OUTPUT: out odd: failed, checks 1
--  OUTPUT: small: passed, checks 0
--  OUTPUT: large: failed, checks 0
--  OUTPUT: even part: passed, checks 2
--  OUTPUT: odd part: failed, checks 1

--  TEST: run -gnatX0 -gnatVa
--  SKIP-WITH: -gnatp the null check is part of the test
--  OUTPUT: index with a call: passed, checks 2
--  OUTPUT: evaluated 1 2
--  OUTPUT: index changed by the callee: passed, checks 2
--  OUTPUT:  3 1
--  OUTPUT: if: passed, checks 2
--  OUTPUT: loops 3
--  OUTPUT: while: passed, checks 8
--  OUTPUT: value 7
--  OUTPUT: declaration: passed, checks 2
--  OUTPUT: declaration, invalid: failed, checks 2
--  OUTPUT: released by the callee: Program_Error, checks 1
--  OUTPUT: FALSE
--  OUTPUT: null: Constraint_Error, checks 0
--  OUTPUT: even: passed, checks 1
--  OUTPUT: odd: failed, checks 1
--  OUTPUT: out odd: failed, checks 1
--  OUTPUT: small: passed, checks 0
--  OUTPUT: large: failed, checks 0
--  OUTPUT: even part: passed, checks 2
--  OUTPUT: odd part: failed, checks 1

pragma Assertion_Policy (Check);

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Predicate_Actual_2 is

   Checks : Natural := 0;

   function Good (K : Integer) return Boolean is
   begin
      Checks := Checks + 1;
      return K < 1000;
   end Good;

   type V is record
      K : Integer := 1;
   end record
     with Dynamic_Predicate => Good (V.K);

   type T is record
      L : null or V;
   end record;
   type T_Arr is array (1 .. 3) of null or V;

   subtype Even is Integer
     with Dynamic_Predicate => Good (Even) and then Even mod 2 = 0;
   subtype Small is Integer with Static_Predicate => Small in 0 .. 9;
   type U is record
      E : null or Even;
      S : null or Small;
   end record;
   type H is record
      I : Integer := 0;
      N : Even := 0;
   end record;
   type HH is record
      B : null or H;
   end record;

   Y    : T := (L => V'(K => 1));
   A    : T_Arr := (others => V'(K => 1));
   Z    : U := (E => 2, S => 3);
   B    : HH := (B => H'(1, 2));
   Idx  : Integer := 1;
   Runs : Natural := 0;

   function Next return Integer is
   begin
      Runs := Runs + 1;
      return Runs;
   end Next;

   procedure Bump (X : in out V; D : Integer) is
   begin
      X.K := X.K + D;
   end Bump;

   procedure Bump_And_Move (X : in out V; D : Integer) is
   begin
      X.K := X.K + D;
      Idx := 2;
   end Bump_And_Move;

   function Bumped (X : in out V; D : Integer) return Integer is
   begin
      X.K := X.K + D;
      return X.K;
   end Bumped;

   procedure Drop (X : in out V) is
   begin
      X.K := 2;
      Y.L := null;
   end Drop;

   procedure Add (X : in out Integer; D : Integer) is
   begin
      X := X + D;
   end Add;

   procedure Give (X : out Integer; D : Integer) is
   begin
      X := D;
   end Give;

   procedure Show (Name : String) is
   begin
      Put_Line (Name & ", checks" & Checks'Image);
      Checks := 0;
   end Show;

   procedure Test (Name : String; P : access procedure) is
   begin
      Checks := 0;
      P.all;
      Show (Name & ": passed");
   exception
      when Assertion_Error  => Show (Name & ": failed");
      when Constraint_Error => Show (Name & ": Constraint_Error");
      when Program_Error    => Show (Name & ": Program_Error");
   end Test;

   procedure Index_Call is begin Bump (A (Next), 1); end Index_Call;
   procedure Index_Var  is begin Bump_And_Move (A (Idx), 1); end Index_Var;
   procedure In_If is
   begin
      if Bumped (Y.L, 1) > 5000 then
         Put_Line ("large");
      end if;
   end In_If;
   procedure In_While is
      N : Natural := 0;
   begin
      while Bumped (Y.L, 1) < 6 loop
         N := N + 1;
      end loop;
      Put_Line ("loops" & N'Image);
   end In_While;
   procedure In_Decl is
      R : constant Integer := Bumped (Y.L, 1);
   begin
      Put_Line ("value" & R'Image);
   end In_Decl;
   procedure In_Decl_Fails is
      R : constant Integer := Bumped (Y.L, 1000);
   begin
      Put_Line ("value" & R'Image);
   end In_Decl_Fails;
   procedure Release is begin Drop (Y.L); end Release;
   procedure Is_Null is
      X : T;
   begin
      Bump (X.L, 1);
   end Is_Null;
   procedure Scalar_Even is begin Add (Z.E, 2); end Scalar_Even;
   procedure Scalar_Odd  is begin Add (Z.E, 1); end Scalar_Odd;
   procedure Scalar_Out  is begin Give (Z.E, 3); end Scalar_Out;
   procedure Scalar_Small is begin Add (Z.S, 1); end Scalar_Small;
   procedure Scalar_Large is begin Add (Z.S, 100); end Scalar_Large;
   procedure Part_Even is begin Add (B.B.N, 2); end Part_Even;
   procedure Part_Odd  is begin Add (B.B.N, 1); end Part_Odd;

begin
   Test ("index with a call", Index_Call'Access);
   Put_Line ("evaluated" & Runs'Image & A (1).K'Image);
   Test ("index changed by the callee", Index_Var'Access);
   Put_Line (A (1).K'Image & A (2).K'Image);
   Test ("if", In_If'Access);
   Test ("while", In_While'Access);
   Test ("declaration", In_Decl'Access);
   Test ("declaration, invalid", In_Decl_Fails'Access);
   Y.L := V'(K => 1);
   Test ("released by the callee", Release'Access);
   Put_Line (Boolean'Image (Y.L = null));
   Test ("null", Is_Null'Access);
   Test ("even", Scalar_Even'Access);
   Test ("odd", Scalar_Odd'Access);
   Test ("out odd", Scalar_Out'Access);
   Test ("small", Scalar_Small'Access);
   Test ("large", Scalar_Large'Access);
   Test ("even part", Part_Even'Access);
   Test ("odd part", Part_Odd'Access);
end Opt_Predicate_Actual_2;
