--  The class-wide invariants that T inherits from its parent type or from an
--  interface are checked for a component null or T of a type that is declared,
--  and frozen, before T. The numbers of checks are those of components of type
--  T, declared after T. The wrong value is assigned while the invariants are
--  switched off.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_invariant_inherited_p.ads support/opt_invariant_inherited_p.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec 1 1 AE
--  OUTPUT: arr 2 2 AE
--  OUTPUT: both 2 1 AE
--  OUTPUT: var 2 1 AE
--  OUTPUT: own 2 2 AE
--  OUTPUT: ext 3 1 AE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  WITH: support/opt_invariant_inherited_p.ads support/opt_invariant_inherited_p.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec 1 1 AE
--  OUTPUT: arr 2 2 AE
--  OUTPUT: both 2 1 AE
--  OUTPUT: var 2 1 AE
--  OUTPUT: own 2 2 AE
--  OUTPUT: ext 3 1 AE

with Ada.Assertions;            use Ada.Assertions;
with Ada.Text_IO;               use Ada.Text_IO;
with Opt_Invariant_Inherited_P; use Opt_Invariant_Inherited_P;

procedure Opt_Invariant_Inherited is

   package P is
      type Value is private with Type_Invariant => Valid_V (Value);
      function Valid_V (X : Value) return Boolean;
      type Rec is private;
      type Arr is private;
      type Both is tagged private;
      type Var (K : Boolean := True) is private;
      type Own is private with Type_Invariant => Valid_O (Own);
      function Valid_O (X : Own) return Boolean;
      type Ext is new Root with private;
      type T1 is new Root with private;
      type T2 is new Iface with private;
      function Valid_I (X : T2) return Boolean;
      type T3 is new Root with private;
      type T4 is new Root and Iface with private;
      function Valid_I (X : T4) return Boolean;
      procedure Set_Rec  (X : in out Rec;  I : Integer);
      procedure Set_Arr  (X : in out Arr;  I : Integer);
      procedure Set_Both (X : in out Both; I : Integer);
      procedure Set_Var  (X : in out Var;  I : Integer);
      procedure Set_Own  (X : in out Own;  I : Integer);
      procedure Set_Ext  (X : in out Ext;  I : Integer);
   private
      type Value is record
         A : Integer := 1;
      end record;

      type Rec is record
         C : null or T1;
      end record;
      type Arr is array (1 .. 2) of null or T2;
      type Both is tagged record
         C : null or T3;
      end record;
      type Var (K : Boolean := True) is record
         case K is
            when True =>
               C : null or T4;
            when False =>
               null;
         end case;
      end record;
      type Own is record
         C : null or T1;
         A : Integer := 1;
      end record;
      type Ext is new Root with record
         C : null or T4;
      end record;
      type T1 is new Root with null record;
      type T2 is new Iface with record
         A : Integer := 1;
      end record;
      type T3 is new Root with record
         V : Value;
      end record;
      type T4 is new Root and Iface with null record;

   end P;

   package body P is
      function Valid_V (X : Value) return Boolean is
      begin
         Checks := Checks + 1;
         return X.A > 0 or else not Strict;
      end Valid_V;
      function Valid_O (X : Own) return Boolean is
      begin
         Checks := Checks + 1;
         return X.A > 0 or else not Strict;
      end Valid_O;
      function Valid_I (X : T2) return Boolean is
      begin
         Checks := Checks + 1;
         return X.A > 0 or else not Strict;
      end Valid_I;
      function Valid_I (X : T4) return Boolean is
      begin
         Checks := Checks + 1;
         return True;
      end Valid_I;
      procedure Set_Rec (X : in out Rec; I : Integer) is
         Y : T1;
      begin
         Strict := False;
         Y.Set (I);
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set_Rec;

      procedure Set_Arr (X : in out Arr; I : Integer) is
         Y : T2;
         Good : T2;
      begin
         Strict := False;
         Y.A := I;
         X := (1 => Good, 2 => Y);
         Strict := True;
         Checks := 0;
      end Set_Arr;

      procedure Set_Both (X : in out Both; I : Integer) is
         Y : T3;
      begin
         Strict := False;
         Y.V.A := I;
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set_Both;

      procedure Set_Var (X : in out Var; I : Integer) is
         Y : T4;
      begin
         Strict := False;
         Y.Set (I);
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set_Var;

      procedure Set_Own (X : in out Own; I : Integer) is
         Y : T1;
      begin
         Strict := False;
         Y.Set (I);
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set_Own;

      procedure Set_Ext (X : in out Ext; I : Integer) is
         Y : T4;
      begin
         Strict := False;
         Y.Set (I);
         X.C := Y;
         Strict := True;
         Checks := 0;
      end Set_Ext;
   end P;
   use P;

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

   type Var_1 is new Var;

   procedure Test_Rec is new Test ("rec", Rec, Set_Rec);
   procedure Test_Arr is new Test ("arr", Arr, Set_Arr);
   procedure Test_Both is new Test ("both", Both, Set_Both);
   procedure Test_Var is new Test ("var", Var_1, Set_Var);
   procedure Test_Own is new Test ("own", Own, Set_Own);
   procedure Test_Ext is new Test ("ext", Ext, Set_Ext);
begin
   Test_Rec;
   Test_Arr;
   Test_Both;
   Test_Var;
   Test_Own;
   Test_Ext;
end Opt_Invariant_Inherited;
