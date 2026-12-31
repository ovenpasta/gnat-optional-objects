--  Phase 2.1: further cases of wrapper placement and freezing (see the
--  comments in the declarative part), all run under valgrind. Values are
--  planted and observed through unchecked conversions (generic Plant).

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with Ada.Unchecked_Deallocation;
with Opt_Edge_Pkg;

procedure Opt_Run_Edge is
   generic
      type T (<>) is private;
      type OT is private;
   package Plant is
      type T_Access is access T;
      type Peek is record P : T_Access; end record;
      function To_O is new Ada.Unchecked_Conversion (Peek, OT);
      function To_Peek is new Ada.Unchecked_Conversion (OT, Peek);
      procedure Free is new Ada.Unchecked_Deallocation (T, T_Access);
      function Ptr (X : OT) return T_Access is (To_Peek (X).P);
      procedure Set (X : in out OT; V : T);
   end Plant;
   package body Plant is
      procedure Set (X : in out OT; V : T) is
         N : T_Access := new T'(V);
      begin
         X := To_O ((P => N));
         Free (N);
      end Set;
   end Plant;

   --  1. Wrapper created by a nested package, T unfrozen in the enclosing
   --  subprogram: the specs are next to T, the bodies at its freeze point
   type T1 is record
      I : Integer;
   end record;
   package P is
      X : null or T1;
      subtype O1 is null or T1;
   end P;
   Y1 : P.O1;          --  the wrapper used in P

   --  2. Homonym types in two nested packages, with wrappers in each
   package Q1 is
      type H is record I : Integer; end record;
   end Q1;
   package Q2 is
      type H is record S : String (1 .. 2); end record;
   end Q2;
   subtype OH1 is null or Q1.H;
   subtype OH2 is null or Q2.H;

   --  3. Constrained array first subtype, unfrozen and frozen
   type A3 is array (1 .. 3) of Integer;
   subtype OA3 is null or A3;
   type A4 is array (1 .. 4) of Integer;
   Z4 : constant A4 := (others => 4);
   subtype OA4 is null or A4;

   --  4. Discriminated record types (definite and indefinite)
   subtype Len is Natural range 0 .. 10;
   type D1 (N : Len := 0) is record
      S : String (1 .. N);
   end record;
   type D2 (N : Natural) is record
      S : String (1 .. N);
   end record;
   subtype OD1 is null or D1;
   subtype OD2 is null or D2;

   --  5. Record extension and variant part with optional components
   type Root is tagged record
      I : Integer;
   end record;
   type Ext is new Root with record
      C : null or T1;
   end record;
   type Var (K : Boolean := False) is record
      case K is
         when True  => C : null or T1;
         when False => null;
      end case;
   end record;

   --  6. Self reference in the completion of an incomplete type that was
   --  already used in a null inclusion
   type List;
   type Holder is record
      L : null or List;
   end record;
   type List is record
      V    : Integer;
      Next : null or List;
   end record;
   subtype OL is null or List;

   package PT1 is new Plant (T1, P.O1);
   package PH1 is new Plant (Q1.H, OH1);
   package PH2 is new Plant (Q2.H, OH2);
   package PA3 is new Plant (A3, OA3);
   package PA4 is new Plant (A4, OA4);
   package PD1 is new Plant (D1, OD1);
   package PD2 is new Plant (D2, OD2);
   package PL is new Plant (List, OL);

   procedure Check (B : Boolean; M : String) is
   begin
      Put_Line ((if B then "ok   " else "FAIL ") & M);
   end Check;
begin
   PT1.Set (P.X, (I => 1));
   Y1 := P.X;
   PT1.Ptr (Y1).I := 2;
   Check (PT1.Ptr (P.X).I = 1, "nested package wrapper");
   declare
      H1, H1b : OH1;
      H2, H2b : OH2;
   begin
      PH1.Set (H1, (I => 7)); H1b := H1;
      PH2.Set (H2, (S => "ab")); H2b := H2;
      Check (PH1.Ptr (H1b).I = 7 and PH2.Ptr (H2b).S = "ab", "homonym types");
   end;
   declare
      X3, Y3 : OA3;
      X4, Y4 : OA4;
   begin
      PA3.Set (X3, (1, 2, 3)); Y3 := X3; PA3.Ptr (Y3) (2) := 0;
      PA4.Set (X4, Z4); Y4 := X4; PA4.Ptr (Y4) (2) := 0;
      Check (PA3.Ptr (X3).all = (1, 2, 3) and PA4.Ptr (X4) (2) = 4, "constrained arrays");
   end;
   declare
      X1, Y1 : OD1;
      X2, Y2 : OD2;
   begin
      PD1.Set (X1, (N => 3, S => "abc")); Y1 := X1;
      PD2.Set (X2, (N => 2, S => "xy")); Y2 := X2;
      PD2.Ptr (Y2).S := "zz";
      Check (PD1.Ptr (Y1).S = "abc" and PD2.Ptr (X2).S = "xy", "discriminated");
   end;
   declare
      E1, E2 : Ext;
      V1, V2 : Var (True);
   begin
      PT1.Set (E1.C, (I => 5)); E2 := E1; PT1.Ptr (E2.C).I := 6;
      PT1.Set (V1.C, (I => 8)); V2 := V1; PT1.Ptr (V2.C).I := 9;
      Check (PT1.Ptr (E1.C).I = 5 and PT1.Ptr (V1.C).I = 8, "extension and variant");
   end;
   declare
      L1, L2 : OL;
      H : Holder;
   begin
      PL.Set (L1, (V => 1, Next => <>));
      PL.Set (PL.Ptr (L1).Next, (V => 2, Next => <>));
      L2 := L1;
      PL.Ptr (PL.Ptr (L2).Next).V := 20;
      H.L := L1;
      Check (PL.Ptr (PL.Ptr (L1).Next).V = 2 and PL.Ptr (PL.Ptr (H.L).Next).V = 2, "completion of incomplete");
   end;
   Opt_Edge_Pkg.Run;
end Opt_Run_Edge;

--  TEST: run -gnatX0
--  WITH: support/opt_edge_pkg.ads support/opt_edge_pkg.adb
--  VALGRIND
--  OUTPUT: ok   nested package wrapper
--  OUTPUT: ok   homonym types
--  OUTPUT: ok   constrained arrays
--  OUTPUT: ok   discriminated
--  OUTPUT: ok   extension and variant
--  OUTPUT: ok   completion of incomplete
--  OUTPUT: opt_edge_pkg ok

--  Each wrapper is declared next to its type: those of the homonym types are
--  in their packages, and that of T1, first named in nested package P, is
--  next to T1, with the bodies of its procedures at the freeze point of T1
--  TEST: compile -gnatX0 -gnatG
--  WITH: support/opt_edge_pkg.ads
--  EXPECT: type opt_run_edge__q1__hNI is record
--  EXPECT: type opt_run_edge__q2__hNI is record
--  EXPECT: procedure opt_run_edge__t1NIA (v : in out
--  EXPECT: freeze opt_run_edge__t1 [
--  EXPECT: freeze opt_run_edge__t1NIA []
--  NOT-EXPECT: : error:
