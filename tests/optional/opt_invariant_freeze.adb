--  A record or array with a component null or T is frozen by an object, 'Size
--  or a protected component, before T, which is declared in another package of
--  the same declarative part: its invariant procedure calls that of T without
--  freezing T in its body. The numbers of checks are those of a component of
--  type T.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_invariant_inherited_p.ads support/opt_invariant_inherited_p.adb support/opt_invariant_freeze_p.ads support/opt_invariant_freeze_p.adb
--  VALGRIND-TASKING
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: inherited 1 1 AE
--  OUTPUT: extension 1 1 AE
--  OUTPUT: own 1 1 AE
--  OUTPUT: tagged 1 1 AE
--  OUTPUT: untagged 1 1 AE
--  OUTPUT: array 2 2 AE
--  OUTPUT: library object 1 1 AE
--  OUTPUT: library size 1 1 AE
--  OUTPUT: library protected 1 1 AE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  WITH: support/opt_invariant_inherited_p.ads support/opt_invariant_inherited_p.adb support/opt_invariant_freeze_p.ads support/opt_invariant_freeze_p.adb
--  VALGRIND-TASKING
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: inherited 1 1 AE
--  OUTPUT: extension 1 1 AE
--  OUTPUT: own 1 1 AE
--  OUTPUT: tagged 1 1 AE
--  OUTPUT: untagged 1 1 AE
--  OUTPUT: array 2 2 AE
--  OUTPUT: library object 1 1 AE
--  OUTPUT: library size 1 1 AE
--  OUTPUT: library protected 1 1 AE

with Ada.Assertions;            use Ada.Assertions;
with Ada.Text_IO;               use Ada.Text_IO;
with Opt_Invariant_Freeze_P;
with Opt_Invariant_Inherited_P; use Opt_Invariant_Inherited_P;

procedure Opt_Invariant_Freeze is

   package Values is
      type T is private with Type_Invariant => Valid (T);
      function Valid (X : T) return Boolean;
      procedure Set (X : in out T; I : Integer);
   private
      type T is record
         A : Integer := 1;
      end record;
   end Values;

   package Inherited is
      type T is new Root with null record;
   end Inherited;

   package Inherited_User is
      type Rec is private;
      procedure Set (X : in out Rec; I : Integer);
   private
      type Rec is record
         C : null or Inherited.T;
      end record;

      Object : Rec;
   end Inherited_User;

   package Extension is
      type T is new Root with private;
   private
      type T is new Root with null record;
   end Extension;

   package Extension_User is
      type Rec is private;
      procedure Set (X : in out Rec; I : Integer);
   private
      type Rec is record
         C : null or Extension.T;
      end record;

      Size_Known : constant Boolean := Rec'Size > 0;
   end Extension_User;

   package Own is
      type T is private with Type_Invariant => Valid (T);
      function Valid (X : T) return Boolean;
      procedure Set (X : in out T; I : Integer);
   private
      type T is record
         A : Integer := 1;
      end record;
   end Own;

   package Own_User is
      type Rec is private;
      procedure Set (X : in out Rec; I : Integer);
   private
      type Rec is record
         C : null or Own.T;
      end record;

      Object : Rec;
   end Own_User;

   package Tagged_Own is
      type T is tagged private with Type_Invariant => Valid (T);
      function Valid (X : T) return Boolean;
      procedure Set (X : in out T; I : Integer);
   private
      type T is tagged record
         A : Integer := 1;
      end record;
   end Tagged_Own;

   package Tagged_Own_User is
      type Rec is private;
      procedure Set (X : in out Rec; I : Integer);
   private
      type Rec is array (1 .. 1) of null or Tagged_Own.T;

      Object : Rec;
   end Tagged_Own_User;

   package Untagged is
      type T is record
         V : Values.T;
      end record;
   end Untagged;

   package Untagged_User is
      type Rec is private;
      procedure Set (X : in out Rec; I : Integer);
   private
      type Rec is record
         C : null or Untagged.T;
      end record;

      protected Prot is
         procedure Clear;
      private
         Data : Rec;
      end Prot;
   end Untagged_User;

   package Table is
      type T is array (1 .. 2) of Values.T;
   end Table;

   package Table_User is
      type Rec is private;
      procedure Set (X : in out Rec; I : Integer);
   private
      type Rec is record
         C : null or Table.T;
      end record;

      Object : Rec;
   end Table_User;

   package body Values is
      function Valid (X : T) return Boolean is
      begin
         Checks := Checks + 1;
         return X.A > 0 or else not Strict;
      end Valid;

      procedure Set (X : in out T; I : Integer) is
      begin
         X.A := I;
      end Set;
   end Values;

   package body Inherited_User is
      procedure Set (X : in out Rec; I : Integer) is
         Y : Inherited.T;
      begin
         Strict := False;
         Y.Set (I);
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set;
   end Inherited_User;

   package body Extension_User is
      procedure Set (X : in out Rec; I : Integer) is
         Y : Extension.T;
      begin
         Strict := False;
         Y.Set (I);
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set;
   end Extension_User;

   package body Own is
      function Valid (X : T) return Boolean is
      begin
         Checks := Checks + 1;
         return X.A > 0 or else not Strict;
      end Valid;

      procedure Set (X : in out T; I : Integer) is
      begin
         X.A := I;
      end Set;
   end Own;

   package body Own_User is
      procedure Set (X : in out Rec; I : Integer) is
         Y : Own.T;
      begin
         Strict := False;
         Own.Set (Y, I);
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set;
   end Own_User;

   package body Tagged_Own is
      function Valid (X : T) return Boolean is
      begin
         Checks := Checks + 1;
         return X.A > 0 or else not Strict;
      end Valid;

      procedure Set (X : in out T; I : Integer) is
      begin
         X.A := I;
      end Set;
   end Tagged_Own;

   package body Tagged_Own_User is
      procedure Set (X : in out Rec; I : Integer) is
         Y : Tagged_Own.T;
      begin
         Strict := False;
         Y.Set (I);
         X (1) := Y;
         Strict := True;
         Checks := 0;
      end Set;
   end Tagged_Own_User;

   package body Untagged_User is
      protected body Prot is
         procedure Clear is
         begin
            Data.C := null;
         end Clear;
      end Prot;

      procedure Set (X : in out Rec; I : Integer) is
         Y : Untagged.T;
      begin
         Strict := False;
         Values.Set (Y.V, I);
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set;
   end Untagged_User;

   package body Table_User is
      procedure Set (X : in out Rec; I : Integer) is
         Y : Table.T;
      begin
         Strict := False;
         Values.Set (Y (2), I);
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set;
   end Table_User;

   generic
      Name : String;
      type T is private;
      with procedure Set (X : in out T; I : Integer);
   procedure Test;

   procedure Test is
      X : T;
   begin
      Put (Name);
      Set (X, 5);
      Put (Checks'Image);
      Set (X, -5);
      Put_Line (" not checked");
   exception
      when Assertion_Error =>
         Put_Line (Checks'Image & " AE");
   end Test;

   procedure Test_Inherited is new Test
     ("inherited", Inherited_User.Rec, Inherited_User.Set);
   procedure Test_Extension is new Test
     ("extension", Extension_User.Rec, Extension_User.Set);
   procedure Test_Own is new Test
     ("own", Own_User.Rec, Own_User.Set);
   procedure Test_Tagged_Own is new Test
     ("tagged", Tagged_Own_User.Rec, Tagged_Own_User.Set);
   procedure Test_Untagged is new Test
     ("untagged", Untagged_User.Rec, Untagged_User.Set);
   procedure Test_Table is new Test
     ("array", Table_User.Rec, Table_User.Set);
   procedure Test_Library_Object is new Test
     ("library object", Opt_Invariant_Freeze_P.Rec, Opt_Invariant_Freeze_P.Set);
   procedure Test_Library_Size is new Test
     ("library size", Opt_Invariant_Freeze_P.Arr, Opt_Invariant_Freeze_P.Set);
   procedure Test_Library_Prot is new Test
     ("library protected", Opt_Invariant_Freeze_P.Prot_Rec, Opt_Invariant_Freeze_P.Set);

begin
   Test_Inherited;
   Test_Extension;
   Test_Own;
   Test_Tagged_Own;
   Test_Untagged;
   Test_Table;
   Test_Library_Object;
   Test_Library_Size;
   Test_Library_Prot;
end Opt_Invariant_Freeze;
