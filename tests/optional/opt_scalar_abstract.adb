--  The primitive "=" of the value type is abstract: the equality of an
--  enclosing array or record, and the comparison with null, stay legal; in an
--  instance, a comparison of optionals behaves as one of two values

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Abstract is
   package P is
      type T is range 1 .. 10;
      function "=" (L, R : T) return Boolean is abstract;
      type A is array (1 .. 2) of Integer;
      function "=" (L, R : A) return Boolean is abstract;
   end P;
   use P;
   type TA is array (1 .. 2) of null or T;
   type Box is record C : null or T; D : null or A; end record;
   T1, T2 : TA := (others => 4);
   B1, B2 : Box;
   X : null or T := 3;

   generic
      type F is array (Positive range <>) of Integer;
      type G2 is private;
   procedure G (V : G2);

   procedure G (V : G2) is
      Y, Z : null or G2 := V;
   begin
      Put_Line (Boolean'Image (V = V) & Boolean'Image (Y = Z));
   end G;

   type Ints is array (Positive range <>) of Integer;
   procedure I is new G (Ints, A);
begin
   begin
      I (A'(1, 2));
   exception
      when Program_Error => Put_Line ("PE");
   end;
   B1.C := 2;
   B2.C := 2;
   Put_Line (Boolean'Image (T1 = T2) & ""
             & Boolean'Image (B1 = B2) & Boolean'Image (X /= null));
end Opt_Scalar_Abstract;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: TRUETRUE
--  OUTPUT: TRUETRUETRUE
--  TEST: run -gnatX0 -O2 -gnatVa
--  VALGRIND
--  OUTPUT: TRUETRUE
--  OUTPUT: TRUETRUETRUE
