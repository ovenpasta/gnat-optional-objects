--  Instances whose actual is a derived type that inherits subprograms with
--  null or D, and types derived in a generic unit.

--  TEST: run -gnatX0
--  WITH: support/opt_inherit_h.ads support/opt_inherit_h.adb
--  VALGRIND
--  OUTPUT: val
--  OUTPUT: null
--  OUTPUT:  4
--  OUTPUT:  5 6

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_inherit_h.ads support/opt_inherit_h.adb
--  VALGRIND
--  OUTPUT: val
--  OUTPUT: null
--  OUTPUT:  4
--  OUTPUT:  5 6

--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_inherit_h.ads support/opt_inherit_h.adb
--  VALGRIND
--  OUTPUT: val
--  OUTPUT: null
--  OUTPUT:  4
--  OUTPUT:  5 6

with Opt_Inherit_H; with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Inherit_Generic is
   package N is
      type I is range 1 .. 100;
      procedure Up (X : in out null or I);
      function Mki return null or I;
      procedure Imgi (X : null or I);
   end N;
   package body N is
      procedure Up (X : in out null or I) is begin if X = null then X := 1;
      else X := I'(X) + 1; end if; end;
      function Mki return null or I is (49);
      procedure Imgi (X : null or I) is begin Put_Line (if X = null then
         "null" else I'(X)'Image); end;
   end N;
   type D is new Opt_Inherit_H.Rec;
   type J is new N.I range 1 .. 50;
   type J2 is new N.I range 1 .. 49;
   procedure Actd (X : in out null or D) is begin Inc (X, 3); end;
   function Mkd return null or D is begin return Get (4); end;
   function "+" (L, R : null or D) return null or D is (null);
   generic
      type T is new Opt_Inherit_H.Rec;
   procedure Fd (V : in out T);
   procedure Fd (V : in out T) is
      procedure Loc (X : null or T) is begin Put_Line (if X = null then
         "null" else "val"); end;
      X : null or T := V;
   begin
      Loc (X); Loc (null);
   end Fd;
   procedure Fdi is new Fd (D);
   procedure Fdp is new Fd (Opt_Inherit_H.Rec);

   generic
      type E is private;
   package Gc is
      type Box is record V : E; end record;
      procedure Put (X : in out null or Box; V : E);
      function Get (X : null or Box) return E;
      type Box2 is new Box;
      function Go (V : E) return E;
   end Gc;
   package body Gc is
      procedure Put (X : in out null or Box;
      V : E) is begin X := Box'(V => V); end;
      function Get (X : null or Box) return E is begin return X.V; end;
      function Go (V : E) return E is
         B : null or Box2;
      begin
         Put (B, V); return Get (B);
      end;
   end Gc;
   package Gci is new Gc (Integer);
   type Box3 is new Gci.Box2;
   type Box4 is new Gci.Box;
   B3 : null or Box3; B4 : null or Box4;
   X : D := Mk (4);
begin
   Fdi (X);
   Put_Line (Gci.Go (4)'Image); Put (B3, 5); Put (B4, 6);
   Put_Line (Get (B3)'Image & Get (B4)'Image);
end Opt_Inherit_Generic;
