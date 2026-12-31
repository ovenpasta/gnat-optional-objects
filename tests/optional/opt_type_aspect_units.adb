--  Aspects of "type T is null or <definition>" declared in another unit, in a
--  nested package, in a private part, in a generic unit and in its body.

with Ada.Assertions; use Ada.Assertions;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO;    use Ada.Text_IO;
with Opt_Type_Aspect_P;
procedure Opt_Type_Aspect_Units is
   package O renames Opt_Type_Aspect_P;
   package G1 is new O.G (Integer, 20);
   package G2 is new O.G (Integer, 3);

   function Id (X : Integer) return Integer is (X);

   generic
      with procedure Run;
   procedure Try (Name : String);

   procedure Try (Name : String) is
   begin
      Run;
      Put_Line (Name & ": none");
   exception
      when Constraint_Error    => Put_Line (Name & ": constraint");
      when X : Assertion_Error =>
         Put_Line
           (Name & ": predicate"
            & (if Exception_Message (X)'Length < 9
               then ", " & Exception_Message (X) else ""));
   end Try;

   X  : O.T;
   Y  : not null O.T;
   C  : O.E;
   Cn : not null O.E;
   U  : O.Inner.U;
   Z  : O.Inner.Z;
   V  : O.Priv := O.Make (4);
   A1 : G1.T;
   A2 : G2.T;
   B1 : G1.E;
   D1 : G1.D;
   type Der is new not null O.T;
   Dn : Der;

   procedure P1 is begin X := O.T (Id (3)); end P1;
   procedure P2 is begin C := O.E'Val (Id (1)); end P2;
   procedure P3 is begin U := O.Inner.U (Id (5)); end P3;
   procedure P4 is begin U := O.Inner.U (Id (6)); end P4;
   procedure P5 is begin Z := O.Inner.Z (Id (8)); end P5;
   procedure P6 is begin V := O.Make (5); end P6;
   procedure P7 is begin A1 := G1.F (19); end P7;
   procedure P8 is begin A1 := G1.F (20); end P8;
   procedure P9 is begin A2 := G2.F (2); end P9;
   procedure P10 is begin A2 := G2.F (3); end P10;
   procedure P11 is begin A1 := G1.F (5); end P11;
   procedure P12 is begin B1 := G1.H (1); end P12;
   procedure P13 is begin D1 := G1.Half (3); end P13;
   procedure P14 is begin Dn := Der (Id (7)); end P14;
   procedure P15 is begin X := null; C := null; U := null; end P15;
   procedure T1 is new Try (P1);
   procedure T2 is new Try (P2);
   procedure T3 is new Try (P3);
   procedure T4 is new Try (P4);
   procedure T5 is new Try (P5);
   procedure T6 is new Try (P6);
   procedure T7 is new Try (P7);
   procedure T8 is new Try (P8);
   procedure T9 is new Try (P9);
   procedure T10 is new Try (P10);
   procedure T11 is new Try (P11);
   procedure T12 is new Try (P12);
   procedure T13 is new Try (P13);
   procedure T14 is new Try (P14);
   procedure T15 is new Try (P15);
begin
   Put_Line (Boolean'(X = null and C = null and G1.X = null)'Image);
   Put_Line (Y'Image & " " & Cn'Image & G1.Y'Image & " " & G2.Z'Image
             & O.Get (V)'Image & Dn'Image);
   Put_Line (O.E'Enum_Rep (Cn)'Image & G1.E'Enum_Rep (G1.Z)'Image
             & Boolean'(G1.D'Small = 0.5)'Image);
   T1 ("T");
   T2 ("E");
   T3 ("U 5");
   T4 ("U 6");
   T5 ("Z");
   T6 ("private");
   T7 ("G1 19");
   T8 ("G1 20");
   T9 ("G2 2");
   T10 ("G2 3");
   T11 ("body");
   T12 ("G1.E");
   T13 ("G1.D");
   T14 ("derived");
   T15 ("null");
end Opt_Type_Aspect_Units;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_type_aspect_p.ads support/opt_type_aspect_p.adb
--  OUTPUT: TRUE
--  OUTPUT:  8 BLUE 1 BLUE 6 8
--  OUTPUT:  200 9TRUE
--  OUTPUT: T: predicate, odd 3
--  OUTPUT: E: predicate
--  OUTPUT: U 5: predicate
--  OUTPUT: U 6: predicate
--  OUTPUT: Z: predicate, z bad 8
--  OUTPUT: private: predicate
--  OUTPUT: G1 19: none
--  OUTPUT: G1 20: predicate
--  OUTPUT: G2 2: none
--  OUTPUT: G2 3: predicate
--  OUTPUT: body: predicate
--  OUTPUT: G1.E: predicate
--  OUTPUT: G1.D: predicate
--  OUTPUT: derived: predicate, odd 7
--  OUTPUT: null: none

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  WITH: support/opt_type_aspect_p.ads support/opt_type_aspect_p.adb
--  OUTPUT: TRUE
--  OUTPUT:  8 BLUE 1 BLUE 6 8
--  OUTPUT:  200 9TRUE
--  OUTPUT: T: predicate, odd 3
--  OUTPUT: E: predicate
--  OUTPUT: U 5: predicate
--  OUTPUT: U 6: predicate
--  OUTPUT: Z: predicate, z bad 8
--  OUTPUT: private: predicate
--  OUTPUT: G1 19: none
--  OUTPUT: G1 20: predicate
--  OUTPUT: G2 2: none
--  OUTPUT: G2 3: predicate
--  OUTPUT: body: predicate
--  OUTPUT: G1.E: predicate
--  OUTPUT: G1.D: predicate
--  OUTPUT: derived: predicate, odd 7
--  OUTPUT: null: none

--  TEST: run -gnatX0 -gnata -gnatVa
--  WITH: support/opt_type_aspect_p.ads support/opt_type_aspect_p.adb
--  OUTPUT: TRUE
--  OUTPUT:  8 BLUE 1 BLUE 6 8
--  OUTPUT:  200 9TRUE
--  OUTPUT: T: predicate, odd 3
--  OUTPUT: E: predicate
--  OUTPUT: U 5: predicate
--  OUTPUT: U 6: predicate
--  OUTPUT: Z: predicate, z bad 8
--  OUTPUT: private: predicate
--  OUTPUT: G1 19: none
--  OUTPUT: G1 20: predicate
--  OUTPUT: G2 2: none
--  OUTPUT: G2 3: predicate
--  OUTPUT: body: predicate
--  OUTPUT: G1.E: predicate
--  OUTPUT: G1.D: predicate
--  OUTPUT: derived: predicate, odd 7
--  OUTPUT: null: none

--  TEST: run -gnatX0
--  WITH: support/opt_type_aspect_p.ads support/opt_type_aspect_p.adb
--  OUTPUT: TRUE
--  OUTPUT:  8 BLUE 1 BLUE 6 8
--  OUTPUT:  200 9TRUE
--  OUTPUT: T: none
--  OUTPUT: E: none
--  OUTPUT: U 5: none
--  OUTPUT: U 6: none
--  OUTPUT: Z: none
--  OUTPUT: private: none
--  OUTPUT: G1 19: none
--  OUTPUT: G1 20: none
--  OUTPUT: G2 2: none
--  OUTPUT: G2 3: none
--  OUTPUT: body: none
--  OUTPUT: G1.E: none
--  OUTPUT: G1.D: none
--  OUTPUT: derived: predicate, odd 7
--  OUTPUT: null: none
