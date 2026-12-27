--  A part of an optional object whose type has a predicate, passed for an out
--  or in out formal: the predicate is checked again after the call, as for
--  the same component without null (lines P: plain, O: optional). Checks
--  counts the evaluations.

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: component P: passed, checks 2
--  OUTPUT: component O: passed, checks 2
--  OUTPUT: local P: passed, checks 2
--  OUTPUT: local O: passed, checks 2
--  OUTPUT: array element P: passed, checks 2
--  OUTPUT: array element O: passed, checks 2
--  OUTPUT: nested P: passed, checks 2
--  OUTPUT: nested O: passed, checks 2
--  OUTPUT: out P: passed, checks 2
--  OUTPUT: out O: passed, checks 2
--  OUTPUT: function P: passed, checks 2
--  OUTPUT: function O: passed, checks 2
--  OUTPUT: protected P: passed, checks 2
--  OUTPUT: protected O: passed, checks 2
--  OUTPUT: entry P: passed, checks 2
--  OUTPUT: entry O: passed, checks 2
--  OUTPUT: task entry P: passed, checks 2
--  OUTPUT: task entry O: passed, checks 2
--  OUTPUT: indirect P: passed, checks 2
--  OUTPUT: indirect O: passed, checks 2
--  OUTPUT: conversion P: passed, checks 3
--  OUTPUT: conversion O: passed, checks 3
--  OUTPUT: in out parameter P: passed, checks 2
--  OUTPUT: in out parameter O: passed, checks 2
--  OUTPUT: inherited P: passed, checks 4
--  OUTPUT: inherited O: passed, checks 4
--  OUTPUT: static predicate P: passed, checks 2
--  OUTPUT: static predicate O: passed, checks 2
--  OUTPUT: scalar component P: passed, checks 0
--  OUTPUT: scalar component O: passed, checks 0
--  OUTPUT: tagged P: passed, checks 2
--  OUTPUT: tagged O: passed, checks 2
--  OUTPUT: dispatching P: passed, checks 0
--  OUTPUT: dispatching O: passed, checks 0
--  OUTPUT: array value P: passed, checks 2
--  OUTPUT: array value O: passed, checks 2
--  OUTPUT: two actuals P: passed, checks 4
--  OUTPUT: two actuals O: passed, checks 4
--  OUTPUT: component P: failed, checks 2
--  OUTPUT: component O: failed, checks 2
--  OUTPUT: local P: failed, checks 2
--  OUTPUT: local O: failed, checks 2
--  OUTPUT: array element P: failed, checks 2
--  OUTPUT: array element O: failed, checks 2
--  OUTPUT: nested P: failed, checks 2
--  OUTPUT: nested O: failed, checks 2
--  OUTPUT: out P: failed, checks 1
--  OUTPUT: out O: failed, checks 1
--  OUTPUT: function P: failed, checks 2
--  OUTPUT: function O: failed, checks 2
--  OUTPUT: protected P: failed, checks 2
--  OUTPUT: protected O: failed, checks 2
--  OUTPUT: entry P: failed, checks 2
--  OUTPUT: entry O: failed, checks 2
--  OUTPUT: task entry P: failed, checks 2
--  OUTPUT: task entry O: failed, checks 2
--  OUTPUT: indirect P: failed, checks 2
--  OUTPUT: indirect O: failed, checks 2
--  OUTPUT: conversion P: failed, checks 2
--  OUTPUT: conversion O: failed, checks 2
--  OUTPUT: in out parameter P: failed, checks 2
--  OUTPUT: in out parameter O: failed, checks 2
--  OUTPUT: inherited P: failed, checks 3
--  OUTPUT: inherited O: failed, checks 3
--  OUTPUT: static predicate P: Constraint_Error, checks 2
--  OUTPUT: static predicate O: Constraint_Error, checks 2
--  OUTPUT: scalar component P: passed, checks 0
--  OUTPUT: scalar component O: passed, checks 0
--  OUTPUT: tagged P: failed, checks 2
--  OUTPUT: tagged O: failed, checks 2
--  OUTPUT: dispatching P: passed, checks 0
--  OUTPUT: dispatching O: passed, checks 0
--  OUTPUT: array value P: failed, checks 2
--  OUTPUT: array value O: failed, checks 2
--  OUTPUT: two actuals P: failed, checks 3
--  OUTPUT: two actuals O: failed, checks 3

--  TEST: run -gnatX0 -O2
--  OUTPUT: component P: passed, checks 2
--  OUTPUT: component O: passed, checks 2
--  OUTPUT: local P: passed, checks 2
--  OUTPUT: local O: passed, checks 2
--  OUTPUT: array element P: passed, checks 2
--  OUTPUT: array element O: passed, checks 2
--  OUTPUT: nested P: passed, checks 2
--  OUTPUT: nested O: passed, checks 2
--  OUTPUT: out P: passed, checks 2
--  OUTPUT: out O: passed, checks 2
--  OUTPUT: function P: passed, checks 2
--  OUTPUT: function O: passed, checks 2
--  OUTPUT: protected P: passed, checks 2
--  OUTPUT: protected O: passed, checks 2
--  OUTPUT: entry P: passed, checks 2
--  OUTPUT: entry O: passed, checks 2
--  OUTPUT: task entry P: passed, checks 2
--  OUTPUT: task entry O: passed, checks 2
--  OUTPUT: indirect P: passed, checks 2
--  OUTPUT: indirect O: passed, checks 2
--  OUTPUT: conversion P: passed, checks 3
--  OUTPUT: conversion O: passed, checks 3
--  OUTPUT: in out parameter P: passed, checks 2
--  OUTPUT: in out parameter O: passed, checks 2
--  OUTPUT: inherited P: passed, checks 4
--  OUTPUT: inherited O: passed, checks 4
--  OUTPUT: static predicate P: passed, checks 2
--  OUTPUT: static predicate O: passed, checks 2
--  OUTPUT: scalar component P: passed, checks 0
--  OUTPUT: scalar component O: passed, checks 0
--  OUTPUT: tagged P: passed, checks 2
--  OUTPUT: tagged O: passed, checks 2
--  OUTPUT: dispatching P: passed, checks 0
--  OUTPUT: dispatching O: passed, checks 0
--  OUTPUT: array value P: passed, checks 2
--  OUTPUT: array value O: passed, checks 2
--  OUTPUT: two actuals P: passed, checks 4
--  OUTPUT: two actuals O: passed, checks 4
--  OUTPUT: component P: failed, checks 2
--  OUTPUT: component O: failed, checks 2
--  OUTPUT: local P: failed, checks 2
--  OUTPUT: local O: failed, checks 2
--  OUTPUT: array element P: failed, checks 2
--  OUTPUT: array element O: failed, checks 2
--  OUTPUT: nested P: failed, checks 2
--  OUTPUT: nested O: failed, checks 2
--  OUTPUT: out P: failed, checks 1
--  OUTPUT: out O: failed, checks 1
--  OUTPUT: function P: failed, checks 2
--  OUTPUT: function O: failed, checks 2
--  OUTPUT: protected P: failed, checks 2
--  OUTPUT: protected O: failed, checks 2
--  OUTPUT: entry P: failed, checks 2
--  OUTPUT: entry O: failed, checks 2
--  OUTPUT: task entry P: failed, checks 2
--  OUTPUT: task entry O: failed, checks 2
--  OUTPUT: indirect P: failed, checks 2
--  OUTPUT: indirect O: failed, checks 2
--  OUTPUT: conversion P: failed, checks 2
--  OUTPUT: conversion O: failed, checks 2
--  OUTPUT: in out parameter P: failed, checks 2
--  OUTPUT: in out parameter O: failed, checks 2
--  OUTPUT: inherited P: failed, checks 3
--  OUTPUT: inherited O: failed, checks 3
--  OUTPUT: static predicate P: Constraint_Error, checks 2
--  OUTPUT: static predicate O: Constraint_Error, checks 2
--  OUTPUT: scalar component P: passed, checks 0
--  OUTPUT: scalar component O: passed, checks 0
--  OUTPUT: tagged P: failed, checks 2
--  OUTPUT: tagged O: failed, checks 2
--  OUTPUT: dispatching P: passed, checks 0
--  OUTPUT: dispatching O: passed, checks 0
--  OUTPUT: array value P: failed, checks 2
--  OUTPUT: array value O: failed, checks 2
--  OUTPUT: two actuals P: failed, checks 3
--  OUTPUT: two actuals O: failed, checks 3

--  TEST: run -gnatX0 -gnatVa
--  OUTPUT: component P: passed, checks 2
--  OUTPUT: component O: passed, checks 2
--  OUTPUT: local P: passed, checks 2
--  OUTPUT: local O: passed, checks 2
--  OUTPUT: array element P: passed, checks 2
--  OUTPUT: array element O: passed, checks 2
--  OUTPUT: nested P: passed, checks 2
--  OUTPUT: nested O: passed, checks 2
--  OUTPUT: out P: passed, checks 2
--  OUTPUT: out O: passed, checks 2
--  OUTPUT: function P: passed, checks 2
--  OUTPUT: function O: passed, checks 2
--  OUTPUT: protected P: passed, checks 2
--  OUTPUT: protected O: passed, checks 2
--  OUTPUT: entry P: passed, checks 2
--  OUTPUT: entry O: passed, checks 2
--  OUTPUT: task entry P: passed, checks 2
--  OUTPUT: task entry O: passed, checks 2
--  OUTPUT: indirect P: passed, checks 2
--  OUTPUT: indirect O: passed, checks 2
--  OUTPUT: conversion P: passed, checks 3
--  OUTPUT: conversion O: passed, checks 3
--  OUTPUT: in out parameter P: passed, checks 2
--  OUTPUT: in out parameter O: passed, checks 2
--  OUTPUT: inherited P: passed, checks 4
--  OUTPUT: inherited O: passed, checks 4
--  OUTPUT: static predicate P: passed, checks 2
--  OUTPUT: static predicate O: passed, checks 2
--  OUTPUT: scalar component P: passed, checks 0
--  OUTPUT: scalar component O: passed, checks 0
--  OUTPUT: tagged P: passed, checks 2
--  OUTPUT: tagged O: passed, checks 2
--  OUTPUT: dispatching P: passed, checks 0
--  OUTPUT: dispatching O: passed, checks 0
--  OUTPUT: array value P: passed, checks 2
--  OUTPUT: array value O: passed, checks 2
--  OUTPUT: two actuals P: passed, checks 4
--  OUTPUT: two actuals O: passed, checks 4
--  OUTPUT: component P: failed, checks 2
--  OUTPUT: component O: failed, checks 2
--  OUTPUT: local P: failed, checks 2
--  OUTPUT: local O: failed, checks 2
--  OUTPUT: array element P: failed, checks 2
--  OUTPUT: array element O: failed, checks 2
--  OUTPUT: nested P: failed, checks 2
--  OUTPUT: nested O: failed, checks 2
--  OUTPUT: out P: failed, checks 1
--  OUTPUT: out O: failed, checks 1
--  OUTPUT: function P: failed, checks 2
--  OUTPUT: function O: failed, checks 2
--  OUTPUT: protected P: failed, checks 2
--  OUTPUT: protected O: failed, checks 2
--  OUTPUT: entry P: failed, checks 2
--  OUTPUT: entry O: failed, checks 2
--  OUTPUT: task entry P: failed, checks 2
--  OUTPUT: task entry O: failed, checks 2
--  OUTPUT: indirect P: failed, checks 2
--  OUTPUT: indirect O: failed, checks 2
--  OUTPUT: conversion P: failed, checks 2
--  OUTPUT: conversion O: failed, checks 2
--  OUTPUT: in out parameter P: failed, checks 2
--  OUTPUT: in out parameter O: failed, checks 2
--  OUTPUT: inherited P: failed, checks 3
--  OUTPUT: inherited O: failed, checks 3
--  OUTPUT: static predicate P: Constraint_Error, checks 2
--  OUTPUT: static predicate O: Constraint_Error, checks 2
--  OUTPUT: scalar component P: passed, checks 0
--  OUTPUT: scalar component O: passed, checks 0
--  OUTPUT: tagged P: failed, checks 2
--  OUTPUT: tagged O: failed, checks 2
--  OUTPUT: dispatching P: passed, checks 0
--  OUTPUT: dispatching O: passed, checks 0
--  OUTPUT: array value P: failed, checks 2
--  OUTPUT: array value O: failed, checks 2
--  OUTPUT: two actuals P: failed, checks 3
--  OUTPUT: two actuals O: failed, checks 3

pragma Assertion_Policy (Check);

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Predicate_Actual is

   Checks : Natural := 0;
   Res    : Integer := 0;

   function Good (K : Integer) return Boolean is
   begin
      Checks := Checks + 1;
      return K < 1000;
   end Good;

   package Types is
      type V is record
         K : Integer := 1;
         M : Integer := 0;
      end record
        with Dynamic_Predicate => Good (V.K);

      type W is new V;

      procedure Bump (X : in out V; D : Integer);
      procedure Set (X : out V; D : Integer);
      function Bumped (X : in out V; D : Integer) return Integer;
      procedure Bump_W (X : in out W; D : Integer);
      procedure Both (X, Y : in out V; D : Integer);
      procedure Add (X : in out Integer; D : Integer);

      --  D1 has another predicate, and inherits Bump

      type D1 is new V with Dynamic_Predicate => Good (D1.K + 1);

      type Digit is range 0 .. 9;
      type Num is record
         K : Digit := 1;
      end record
        with Predicate => Good (Integer (Num.K) + (if Num.K = 7 then 2000
                                                   else 0)),
             Predicate_Failure => raise Constraint_Error with "seven";
      procedure Bump (X : in out Num; D : Integer);

      type R is tagged record
         K : Integer := 1;
      end record;
      procedure Bump (X : in out R; D : Integer);
      type R2 is new R with null record
        with Dynamic_Predicate => Good (R2.K);

      type Arr is array (Positive range <>) of Integer;
      type Low is array (Positive range <>) of Integer
        with Dynamic_Predicate => Good (Low (Low'First));
      procedure Fill (X : in out Low; D : Integer);
   end Types;

   package body Types is
      procedure Bump (X : in out V; D : Integer) is
      begin
         X.K := X.K + D;
      end Bump;

      procedure Set (X : out V; D : Integer) is
      begin
         X := (D, D);
      end Set;

      function Bumped (X : in out V; D : Integer) return Integer is
      begin
         X.K := X.K + D;
         return X.K;
      end Bumped;

      procedure Bump_W (X : in out W; D : Integer) is
      begin
         X.K := X.K + D;
      end Bump_W;

      procedure Both (X, Y : in out V; D : Integer) is
      begin
         X.K := X.K + 1;
         Y.K := Y.K + D;
      end Both;

      procedure Add (X : in out Integer; D : Integer) is
      begin
         X := X + D;
      end Add;

      procedure Bump (X : in out Num; D : Integer) is
      begin
         X.K := (if D > 1000 then 7 else 3);
      end Bump;

      procedure Bump (X : in out R; D : Integer) is
      begin
         X.K := X.K + D;
      end Bump;

      procedure Fill (X : in out Low; D : Integer) is
      begin
         X (X'First) := D;
      end Fill;
   end Types;
   use Types;

   protected Prot is
      procedure Bump (X : in out V; D : Integer);
      entry Wait (X : in out V; D : Integer);
   end Prot;

   protected body Prot is
      procedure Bump (X : in out V; D : Integer) is
      begin
         X.K := X.K + D;
      end Bump;

      entry Wait (X : in out V; D : Integer) when True is
      begin
         X.K := X.K + D;
      end Wait;
   end Prot;

   task Tsk is
      entry Wait (X : in out V; D : Integer);
   end Tsk;

   task body Tsk is
   begin
      loop
         select
            accept Wait (X : in out V; D : Integer) do
               X.K := X.K + D;
            end Wait;
         or
            terminate;
         end select;
      end loop;
   end Tsk;

   Ptr : constant access procedure (X : in out V; D : Integer) := Bump'Access;
   Two : Positive := 2;


   type TP is record
      L : V;
   end record;
   type T1P is record
      R : TP;
   end record;
   type T2P is record
      L : D1;
   end record;
   type T3P is record
      L : Num;
   end record;
   type T4P is record
      L : R2;
   end record;
   type T5P is record
      L : Low (1 .. 3);
   end record;
   type T6P is array (1 .. 3) of V;

   procedure GoP (X : in out TP; D : Integer) is
   begin
      Bump (X.L, D);
   end GoP;


   type TO is record
      L : null or V;
   end record;
   type T1O is record
      R : null or TO;
   end record;
   type T2O is record
      L : null or D1;
   end record;
   type T3O is record
      L : null or Num;
   end record;
   type T4O is record
      L : null or R2;
   end record;
   type T5O is record
      L : null or Low;
   end record;
   type T6O is array (1 .. 3) of null or V;

   procedure GoO (X : in out TO; D : Integer) is
   begin
      Bump (X.L, D);
   end GoO;


   procedure Show (Name : String; Outcome : String) is
   begin
      Put_Line (Name & ": " & Outcome & ", checks" & Checks'Image);
   end Show;

begin
   for D in 5 .. 6 loop
      null;
   end loop;

   for D of Arr'(5, 5000) loop

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (YP.L, D);
         Show ("component P", "passed");
      exception
         when Assertion_Error => Show ("component P", "failed");
         when Constraint_Error => Show ("component P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (YO.L, D);
         Show ("component O", "passed");
      exception
         when Assertion_Error => Show ("component O", "failed");
         when Constraint_Error => Show ("component O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (XP, D);
         Show ("local P", "passed");
      exception
         when Assertion_Error => Show ("local P", "failed");
         when Constraint_Error => Show ("local P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (XO, D);
         Show ("local O", "passed");
      exception
         when Assertion_Error => Show ("local O", "failed");
         when Constraint_Error => Show ("local O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (AP (Two), D);
         Show ("array element P", "passed");
      exception
         when Assertion_Error => Show ("array element P", "failed");
         when Constraint_Error => Show ("array element P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (AO (Two), D);
         Show ("array element O", "passed");
      exception
         when Assertion_Error => Show ("array element O", "failed");
         when Constraint_Error => Show ("array element O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (NP.R.L, D);
         Show ("nested P", "passed");
      exception
         when Assertion_Error => Show ("nested P", "failed");
         when Constraint_Error => Show ("nested P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (NO.R.L, D);
         Show ("nested O", "passed");
      exception
         when Assertion_Error => Show ("nested O", "failed");
         when Constraint_Error => Show ("nested O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Set (YP.L, D);
         Show ("out P", "passed");
      exception
         when Assertion_Error => Show ("out P", "failed");
         when Constraint_Error => Show ("out P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Set (YO.L, D);
         Show ("out O", "passed");
      exception
         when Assertion_Error => Show ("out O", "failed");
         when Constraint_Error => Show ("out O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Res := Bumped (YP.L, D);
         Show ("function P", "passed");
      exception
         when Assertion_Error => Show ("function P", "failed");
         when Constraint_Error => Show ("function P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Res := Bumped (YO.L, D);
         Show ("function O", "passed");
      exception
         when Assertion_Error => Show ("function O", "failed");
         when Constraint_Error => Show ("function O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Prot.Bump (YP.L, D);
         Show ("protected P", "passed");
      exception
         when Assertion_Error => Show ("protected P", "failed");
         when Constraint_Error => Show ("protected P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Prot.Bump (YO.L, D);
         Show ("protected O", "passed");
      exception
         when Assertion_Error => Show ("protected O", "failed");
         when Constraint_Error => Show ("protected O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Prot.Wait (YP.L, D);
         Show ("entry P", "passed");
      exception
         when Assertion_Error => Show ("entry P", "failed");
         when Constraint_Error => Show ("entry P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Prot.Wait (YO.L, D);
         Show ("entry O", "passed");
      exception
         when Assertion_Error => Show ("entry O", "failed");
         when Constraint_Error => Show ("entry O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Tsk.Wait (YP.L, D);
         Show ("task entry P", "passed");
      exception
         when Assertion_Error => Show ("task entry P", "failed");
         when Constraint_Error => Show ("task entry P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Tsk.Wait (YO.L, D);
         Show ("task entry O", "passed");
      exception
         when Assertion_Error => Show ("task entry O", "failed");
         when Constraint_Error => Show ("task entry O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Ptr.all (YP.L, D);
         Show ("indirect P", "passed");
      exception
         when Assertion_Error => Show ("indirect P", "failed");
         when Constraint_Error => Show ("indirect P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Ptr.all (YO.L, D);
         Show ("indirect O", "passed");
      exception
         when Assertion_Error => Show ("indirect O", "failed");
         when Constraint_Error => Show ("indirect O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump_W (W (YP.L), D);
         Show ("conversion P", "passed");
      exception
         when Assertion_Error => Show ("conversion P", "failed");
         when Constraint_Error => Show ("conversion P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump_W (W (YO.L), D);
         Show ("conversion O", "passed");
      exception
         when Assertion_Error => Show ("conversion O", "failed");
         when Constraint_Error => Show ("conversion O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         GoP (YP, D);
         Show ("in out parameter P", "passed");
      exception
         when Assertion_Error => Show ("in out parameter P", "failed");
         when Constraint_Error => Show ("in out parameter P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         GoO (YO, D);
         Show ("in out parameter O", "passed");
      exception
         when Assertion_Error => Show ("in out parameter O", "failed");
         when Constraint_Error => Show ("in out parameter O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (ZP.L, D);
         Show ("inherited P", "passed");
      exception
         when Assertion_Error => Show ("inherited P", "failed");
         when Constraint_Error => Show ("inherited P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (ZO.L, D);
         Show ("inherited O", "passed");
      exception
         when Assertion_Error => Show ("inherited O", "failed");
         when Constraint_Error => Show ("inherited O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (EP.L, D);
         Show ("static predicate P", "passed");
      exception
         when Assertion_Error => Show ("static predicate P", "failed");
         when Constraint_Error => Show ("static predicate P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (EO.L, D);
         Show ("static predicate O", "passed");
      exception
         when Assertion_Error => Show ("static predicate O", "failed");
         when Constraint_Error => Show ("static predicate O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Add (YP.L.K, D);
         Show ("scalar component P", "passed");
      exception
         when Assertion_Error => Show ("scalar component P", "failed");
         when Constraint_Error => Show ("scalar component P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Add (YO.L.K, D);
         Show ("scalar component O", "passed");
      exception
         when Assertion_Error => Show ("scalar component O", "failed");
         when Constraint_Error => Show ("scalar component O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (GP.L, D);
         Show ("tagged P", "passed");
      exception
         when Assertion_Error => Show ("tagged P", "failed");
         when Constraint_Error => Show ("tagged P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (GO.L, D);
         Show ("tagged O", "passed");
      exception
         when Assertion_Error => Show ("tagged O", "failed");
         when Constraint_Error => Show ("tagged O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (R'Class (GP.L), D);
         Show ("dispatching P", "passed");
      exception
         when Assertion_Error => Show ("dispatching P", "failed");
         when Constraint_Error => Show ("dispatching P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Bump (R'Class (GO.L), D);
         Show ("dispatching O", "passed");
      exception
         when Assertion_Error => Show ("dispatching O", "failed");
         when Constraint_Error => Show ("dispatching O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Fill (SP.L, D);
         Show ("array value P", "passed");
      exception
         when Assertion_Error => Show ("array value P", "failed");
         when Constraint_Error => Show ("array value P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Fill (SO.L, D);
         Show ("array value O", "passed");
      exception
         when Assertion_Error => Show ("array value O", "failed");
         when Constraint_Error => Show ("array value O", "Constraint_Error");
      end;

      declare
         XP : V := V'(1, 1);
         YP : TP := (L => V'(1, 1));
         NP : T1P := (R => TP'(L => V'(1, 1)));
         ZP : T2P := (L => D1'(1, 1));
         EP : T3P := (L => Num'(K => 1));
         GP : T4P := (L => R2'(K => 1));
         SP : T5P := (L => Low'(1, 2, 3));
         AP : T6P := (others => V'(1, 1));
      begin
         Checks := 0;
         Both (YP.L, XP, D);
         Show ("two actuals P", "passed");
      exception
         when Assertion_Error => Show ("two actuals P", "failed");
         when Constraint_Error => Show ("two actuals P", "Constraint_Error");
      end;

      declare
         XO : null or V := V'(1, 1);
         YO : TO := (L => V'(1, 1));
         NO : T1O := (R => TO'(L => V'(1, 1)));
         ZO : T2O := (L => D1'(1, 1));
         EO : T3O := (L => Num'(K => 1));
         GO : T4O := (L => R2'(K => 1));
         SO : T5O := (L => Low'(1, 2, 3));
         AO : T6O := (others => V'(1, 1));
      begin
         Checks := 0;
         Both (YO.L, XO, D);
         Show ("two actuals O", "passed");
      exception
         when Assertion_Error => Show ("two actuals O", "failed");
         when Constraint_Error => Show ("two actuals O", "Constraint_Error");
      end;
   end loop;
end Opt_Predicate_Actual;
