--  A formal type derived from null or T, T composite, denotes its actual in an
--  instance: this is null or T itself, not a new type (see opt_derive_reject),
--  whose values are copied and released as usual

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Derive_Formal is
   type Rec is record C : Integer; S : null or String; end record;
   subtype Opt is null or Rec;
   subtype Opt2 is Opt;

   generic
      type F is new Opt;
   package G is
      X, Y : F;
      procedure Swap (A, B : in out F);
      function Copy (A : F) return F;
   end G;
   package body G is
      procedure Swap (A, B : in out F) is
         T : constant F := A;
      begin
         A := B;
         B := T;
      end Swap;
      function Copy (A : F) return F is
         type Vec is array (1 .. 2) of F;
         V : constant Vec := (others => A);
      begin
         return V (2);
      end Copy;
   end G;

   --  The parent is itself a formal type, or a formal type of an enclosing
   --  instance

   generic
      type T is private;
      type U is new T;
   package G2 is
      X, Y : U;
   end G2;

   generic
      type T is private;
   package Outer is
      generic
         type U is new T;
      package Inner is
         X, Y : U;
      end Inner;
   end Outer;

   package I1 is new G (Opt);
   package I2 is new G (Opt2);
   package I3 is new G2 (Opt, Opt);
   package I4 is new Outer (Opt);
   package I5 is new I4.Inner (Opt2);

   procedure Put (O : Opt) is
   begin
      Put_Line (if O = null then "null" else O.C'Image & " " & O.S);
   end Put;
begin
   I1.X := Rec'(1, "one");
   I1.Y := I1.X;
   I1.X := null;
   Put (I1.X);
   Put (I1.Y);
   I1.Swap (I1.X, I1.Y);
   Put (I1.X);
   Put (I1.Y);
   I2.X := I1.Copy (I1.X);
   I1.X := null;
   Put (I2.X);
   I3.X := Rec'(3, "three");
   I3.Y := I3.X;
   I3.X := null;
   Put (I3.Y);
   I5.X := I3.Y;
   I5.Y := I5.X;
   I5.X := null;
   I3.Y := null;
   Put (I5.Y);
end Opt_Derive_Formal;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: null
--  OUTPUT:  1 one
--  OUTPUT:  1 one
--  OUTPUT: null
--  OUTPUT:  1 one
--  OUTPUT:  3 three
--  OUTPUT:  3 three

--  TEST: run -gnatX0 -O2 -gnatn
--  OUTPUT: null
--  OUTPUT:  1 one
--  OUTPUT:  1 one
--  OUTPUT: null
--  OUTPUT:  1 one
--  OUTPUT:  3 three
--  OUTPUT:  3 three

--  TEST: run -gnatX0 -O2 -gnatN
--  OUTPUT: null
--  OUTPUT:  1 one
--  OUTPUT:  1 one
--  OUTPUT: null
--  OUTPUT:  1 one
--  OUTPUT:  3 three
--  OUTPUT:  3 three

--  TEST: run -gnatX0 -gnatVa -gnata
--  OUTPUT: null
--  OUTPUT:  1 one
--  OUTPUT:  1 one
--  OUTPUT: null
--  OUTPUT:  1 one
--  OUTPUT:  3 three
--  OUTPUT:  3 three
