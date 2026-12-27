--  Type_Invariant of an actual that is the value of an optional component,
--  checked by the caller after the call of an inherited subprogram or for a
--  view conversion (lines P: plain, O: optional).

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: extension P: passed, checks 1
--  OUTPUT: extension P: failed, checks 1
--  OUTPUT: extension O: passed, checks 1
--  OUTPUT: extension O: failed, checks 1
--  OUTPUT: prefixed O: passed, checks 1
--  OUTPUT: prefixed O: failed, checks 1
--  OUTPUT: private P: passed, checks 1
--  OUTPUT: private P: failed, checks 1
--  OUTPUT: private O: passed, checks 1
--  OUTPUT: private O: failed, checks 1
--  OUTPUT: conversion P: passed, checks 1
--  OUTPUT: conversion P: failed, checks 1
--  OUTPUT: conversion O: passed, checks 1
--  OUTPUT: conversion O: failed, checks 1

--  TEST: run -gnatX0 -O2
--  OUTPUT: extension P: passed, checks 1
--  OUTPUT: extension P: failed, checks 1
--  OUTPUT: extension O: passed, checks 1
--  OUTPUT: extension O: failed, checks 1
--  OUTPUT: prefixed O: passed, checks 1
--  OUTPUT: prefixed O: failed, checks 1
--  OUTPUT: private P: passed, checks 1
--  OUTPUT: private P: failed, checks 1
--  OUTPUT: private O: passed, checks 1
--  OUTPUT: private O: failed, checks 1
--  OUTPUT: conversion P: passed, checks 1
--  OUTPUT: conversion P: failed, checks 1
--  OUTPUT: conversion O: passed, checks 1
--  OUTPUT: conversion O: failed, checks 1

--  TEST: run -gnatX0 -gnatVa
--  OUTPUT: extension P: passed, checks 1
--  OUTPUT: extension P: failed, checks 1
--  OUTPUT: extension O: passed, checks 1
--  OUTPUT: extension O: failed, checks 1
--  OUTPUT: prefixed O: passed, checks 1
--  OUTPUT: prefixed O: failed, checks 1
--  OUTPUT: private P: passed, checks 1
--  OUTPUT: private P: failed, checks 1
--  OUTPUT: private O: passed, checks 1
--  OUTPUT: private O: failed, checks 1
--  OUTPUT: conversion P: passed, checks 1
--  OUTPUT: conversion P: failed, checks 1
--  OUTPUT: conversion O: passed, checks 1
--  OUTPUT: conversion O: failed, checks 1

pragma Assertion_Policy (Check);

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Predicate_Actual_3 is

   Checks : Natural := 0;

   package Counting is
      function Good (K : Integer) return Boolean;
   end Counting;

   package body Counting is
      function Good (K : Integer) return Boolean is
      begin
         Checks := Checks + 1;
         return K < 1000;
      end Good;
   end Counting;

   package Roots is
      type Root is tagged record
         K : Integer := 1;
      end record;
      procedure Bump (X : in out Root; D : Integer);

      type Plain is record
         K : Integer := 1;
      end record;
   end Roots;

   package body Roots is
      procedure Bump (X : in out Root; D : Integer) is
      begin
         X.K := X.K + D;
      end Bump;
   end Roots;

   package Exts is
      --  Bump is inherited by a private extension with an invariant

      type Ext is new Roots.Root with private
        with Type_Invariant => Is_Good (Ext);
      function Is_Good (X : Ext) return Boolean;
      function Make return Ext;

      --  A private type with an invariant, and a type derived from it

      type Priv is private with Type_Invariant => Is_Good (Priv);
      function Is_Good (X : Priv) return Boolean;
      procedure Bump (X : in out Priv; D : Integer);
      function Get (X : Priv) return Integer;
   private
      type Ext is new Roots.Root with null record;
      function Is_Good (X : Ext) return Boolean is (Counting.Good (X.K));
      function Make return Ext is (Roots.Root with null record);
      type Priv is record
         K : Integer := 1;
      end record;
      function Is_Good (X : Priv) return Boolean is (Counting.Good (X.K));
      function Get (X : Priv) return Integer is (X.K);
   end Exts;

   package body Exts is
      procedure Bump (X : in out Priv; D : Integer) is
      begin
         X.K := X.K + D;
      end Bump;
   end Exts;

   use Exts;
   type Priv_D is new Priv;

   type Rec_P is record
      E : Ext;
      P : Priv;
      D : Priv_D;
   end record;
   type Rec_O is record
      E : null or Ext;
      P : null or Priv;
      D : null or Priv_D;
   end record;

   procedure Show (Name : String) is
   begin
      Put_Line (Name & ", checks" & Checks'Image);
      Checks := 0;
   end Show;

   E0 : Ext;
   P0 : Priv;
   D0 : Priv_D;
   P  : Rec_P;
   O  : Rec_O := (E0, P0, D0);

   procedure Test (Name : String; P : access procedure (D : Integer)) is
   begin
      for D of String'("+*") loop
         begin
            Checks := 0;
            P.all (if D = '+' then 5 else 5000);
            Show (Name & ": passed");
         exception
            when Assertion_Error => Show (Name & ": failed");
         end;
      end loop;
   end Test;

   procedure Ext_P  (D : Integer) is begin Bump (P.E, D); end Ext_P;
   procedure Ext_O  (D : Integer) is begin Bump (O.E, D); end Ext_O;
   procedure Pre_O  (D : Integer) is begin O.E.Bump (D); end Pre_O;
   procedure Priv_P (D : Integer) is begin Bump (P.P, D); end Priv_P;
   procedure Priv_O (D : Integer) is begin Bump (O.P, D); end Priv_O;
   procedure Conv_P (D : Integer) is begin Bump (Priv (P.D), D); end Conv_P;
   procedure Conv_O (D : Integer) is begin Bump (Priv (O.D), D); end Conv_O;

begin
   Test ("extension P", Ext_P'Access);
   Test ("extension O", Ext_O'Access);
   E0 := Make;
   O.E := E0;
   Test ("prefixed O", Pre_O'Access);
   Test ("private P", Priv_P'Access);
   Test ("private O", Priv_O'Access);
   Test ("conversion P", Conv_P'Access);
   Test ("conversion O", Conv_O'Access);
end Opt_Predicate_Actual_3;
