--  A generic declaration does not freeze the types that it names (RM
--  13.14): representation clauses, pragmas and delayed aspects of a type T
--  are allowed after a generic unit that uses "null or T", also in a body
--  that is only loaded for an instance (Opt_Grc_Q)

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_grc_q.ads support/opt_grc_q.adb
--  VALGRIND
--  OUTPUT: B 5
--  OUTPUT: F TRUE
--  OUTPUT: R TRUE 128
--  OUTPUT: S TRUE 256
--  OUTPUT: A TRUE 16
--  OUTPUT: Q TRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_grc_q.ads support/opt_grc_q.adb
--  VALGRIND
--  OUTPUT: B 5
--  OUTPUT: F TRUE
--  OUTPUT: R TRUE 128
--  OUTPUT: S TRUE 256
--  OUTPUT: A TRUE 16
--  OUTPUT: Q TRUE

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Grc_Q;

procedure Opt_Generic_Rep_Clause is
   type C is (A, B, D);
   type F is delta 0.25 range 0.0 .. 10.0;
   type R is record I : Integer; K : Boolean; end record;
   type S is record I : Integer; end record;
   type P is record K1, K2 : Boolean; end record;
   type E is (X, Y) with Size => E_Size;

   generic
   package G is
      VC : null or C;
      VF : null or F;
      VR : null or R;
      VS : null or S;
      VP : null or P;
      VE : null or E;
      procedure Set (X1 : null or C; X2 : null or R);
   end G;

   for C use (A => 1, B => 5, D => 9);
   for F'Small use 0.125;
   for R use record
      K at 0 range 0 .. 7;
      I at 8 range 0 .. 31;
   end record;
   for R'Size use 128;
   for S'Size use 256;
   pragma Pack (P);
   E_Size : constant := 16;

   package body G is
      procedure Set (X1 : null or C; X2 : null or R) is
      begin
         VC := X1;
         VR := X2;
      end Set;
   end G;

   package I is new G;
   package Q is new Opt_Grc_Q.G;
begin
   I.Set (B, R'(4, True));
   Put_Line (C'Image (I.VC) & C'Enum_Rep (B)'Image);
   I.VF := 0.125;
   Put_Line ("F " & Boolean'Image (I.VF = 0.125));
   Put_Line ("R " & Boolean'Image (I.VR = R'(4, True)) & R'Size'Image);
   I.VS := S'(I => 3);
   I.VP := P'(True, False);
   Put_Line ("S " & Boolean'Image (I.VS = S'(I => 3)
                                   and then I.VP = P'(True, False))
             & S'Size'Image);
   I.VE := Y;
   Put_Line ("A " & Boolean'Image (I.VE = Y) & E'Size'Image);
   Put_Line ("Q " & Boolean'Image (Q.Check));
end Opt_Generic_Rep_Clause;
