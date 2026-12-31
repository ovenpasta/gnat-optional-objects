--  A type derived from an optional scalar subtype with a predicate inherits
--  the predicate; it is checked for values only, null satisfies it (3.2.4
--  (29.2)), so that its expression is not evaluated for null

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Derive_Pred is
   Bad   : Natural := 0;
   Tot   : Natural := 0;
   Calls : Natural := 0;

   procedure Check (Id : Integer; OK : Boolean) is
   begin
      Tot := Tot + 1;

      if not OK then
         Bad := Bad + 1;
         Put_Line ("wrong:" & Id'Image);
      end if;
   end Check;

   function Good (X : Integer) return Boolean;
   function Good (X : Integer) return Boolean is
   begin
      Calls := Calls + 1;
      return X /= 7;
   end Good;

   generic
      with procedure Proc;
   procedure Fails (Id : Integer);

   procedure Fails (Id : Integer) is
   begin
      Proc;
      Check (Id, False);
   exception
      when Assertion_Error => Check (Id, True);
   end Fails;

   subtype Val is Integer range 1 .. 100;
   subtype S is null or Val with Dynamic_Predicate => Good (S);

   procedure Direct is
      type D is new S;
      subtype Vd is not null D;
      X : D;
      N : null or Val;
      I : Integer := 7;

      function Next (X : D) return D is (if X = null then null else X + 1);

      procedure R1 is begin X := 7; end R1;
      procedure R2 is begin X := D (I); end R2;
      procedure R3 is begin X := Next (6); end R3;
      procedure R4 is begin X := D'Value ("7"); end R4;
      procedure F1 is new Fails (R1);
      procedure F2 is new Fails (R2);
      procedure F3 is new Fails (R3);
      procedure F4 is new Fails (R4);
   begin
      X := null;
      X := D (N);
      X := Next (X);
      X := D'Value ("null");
      Check (1, X = null and then X in D);
      Check (2, Calls = 0);
      X := 6;
      Check (3, Calls > 0 and then X = 6);
      F1 (4);
      F2 (5);
      F3 (6);
      F4 (7);
      Check (8, X = 6 and then D'(null) not in Vd);
      Check (9, I not in S);
      I := 8;
      X := D (I);
      Check (10, Integer (X) = 8);
   end Direct;

   --  Constraints and further predicates

   procedure Levels is
      subtype S1 is S range 5 .. 50;
      type D1 is new S1 range 6 .. 40;
      subtype E is D1 with Dynamic_Predicate => E /= 20;
      type D2 is new E;
      subtype F is D2 range 6 .. 30;
      X : F;
      Y : D2 := 40;

      procedure R1 is begin X := 7; end R1;
      procedure R2 is begin X := 20; end R2;
      procedure R3 is begin X := Y; end R3;
      procedure F1 is new Fails (R1);
      procedure F2 is new Fails (R2);
   begin
      Check (21, X = null);
      F1 (22);
      F2 (23);

      begin
         R3;
         Check (24, False);
      exception
         when Constraint_Error => Check (24, True);
      end;

      Y := null;
      X := Y;
      Check (25, X = null);
   end Levels;

   --  Predicates that mention null have for a value the meaning they have in
   --  the parent subtype; null is allowed by all of them

   procedure With_Null is
      subtype A is null or Integer
        with Dynamic_Predicate => A in null | 3 .. 5;
      subtype B is null or Integer
        with Dynamic_Predicate => B = null or else B > 9;
      type C is null or (Red, Green, Blue) with Dynamic_Predicate => C /= Red;
      type DA is new A;
      type DB is new B;
      type DC is new C;
      X : DA := 4;
      Y : DB := 10;
      Z : DC := Blue;

      procedure R1 is begin X := 6; end R1;
      procedure R2 is begin Y := 9; end R2;
      procedure R3 is begin Z := Red; end R3;
      procedure F1 is new Fails (R1);
      procedure F2 is new Fails (R2);
      procedure F3 is new Fails (R3);
   begin
      F1 (31);
      F2 (32);
      F3 (33);
      X := null;
      Y := null;
      Z := null;
      Check (34, X = null and then Y = null and then Z = null);
   end With_Null;

   --  In an instance, with a parent that has the predicate outside

   generic
   package Gen is
      type D is new S range 2 .. 9;
      X : D;
      procedure Set (V : Integer);
   end Gen;

   package body Gen is
      procedure Set (V : Integer) is
      begin
         X := D (V);
      end Set;
   end Gen;

   package Inst is new Gen;
   use type Inst.D;
   procedure R1 is begin Inst.Set (7); end R1;
   procedure F1 is new Fails (R1);

begin
   Direct;
   Levels;
   With_Null;
   Check (41, Inst.X = null);
   F1 (42);
   Inst.Set (8);
   Check (43, Inst.X = 8);
   Put_Line (Bad'Image & " of" & Tot'Image);
end Opt_Derive_Pred;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  0 of 22
