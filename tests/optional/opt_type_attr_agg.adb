--  Image attributes of optional scalar types as components of aggregates, in
--  all the contexts, for null ("NULL", 4 characters) and for values with an
--  image of 4 characters. Also 'Value, 'Enum_Val and attributes with a null
--  check there.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Unchecked_Deallocation;
procedure Opt_Type_Attr_Agg is
   type I is null or range 1 .. 999;
   type E is null or (Aaaa, Bbbb, Cccc);
   type V is range 1 .. 999;
   subtype O is null or V;
   type H is (Low, High);
   for H use (2, 7);
   subtype OH is null or H;

   subtype S4 is String (1 .. 4);
   type Q is record
      A : Integer;
      S : S4;
   end record;
   type W is record
      S : Wide_String (1 .. 4);
      Z : Wide_Wide_String (1 .. 4);
   end record;
   type D (L : Integer) is record
      S : String (1 .. L);
   end record;
   type SA is array (1 .. 2) of S4;
   type QA is array (1 .. 2) of Q;
   type N is record
      C : Q;
      B : SA;
   end record;
   type TR is tagged record
      S : S4;
   end record;
   type TE is new TR with record
      S2 : S4;
   end record;
   type Vals is record
      A : I;
      B : E;
      C : O;
      F : OH;
   end record;
   type AQ is access Q;
   type AD is access D;
   procedure Free is new Ada.Unchecked_Deallocation (Q, AQ);
   procedure Free is new Ada.Unchecked_Deallocation (D, AD);

   function Make (X : I) return Q is (A => 1, S => I'Image (X));
   function Make_D (X : I) return D is
   begin
      return (4, I'Image (X));
   end Make_D;
   procedure Put (X : Q) is
   begin
      Put (X.S);
   end Put;
   procedure Put (X : D) is
   begin
      Put (X.S);
   end Put;
   procedure Put_Q (X : Q) renames Put;
   function Img (X : I) return String is (I'Image (X));

   procedure Test (X : I; Y : E; Z : O) is
      Q1 : Q := (3, I'Image (X));
      Q2 : constant Q := (A => 4, S => O'Image (Z));
      D1 : D := (4, E'Image (Y));
      W1 : constant W := (I'Wide_Image (X), O'Wide_Wide_Image (Z));
      A1 : SA := (I'Image (X), E'Image (Y));
      A2 : constant QA := (others => (3, I'Image (X)));
      N1 : N := (C => (1, E'Image (Y)), B => (others => O'Image (Z)));
      T1 : constant TR := (S => I'Image (X));
      T2 : TE := (I'Image (X), E'Image (Y));
      T3 : constant TE := (T1 with S2 => O'Image (Z));
      P1 : AQ := new Q'(3, I'Image (X));
      P2 : AD := new D'(4, I'Image (X));
      F1 : null or Q := (3, I'Image (X));
   begin
      Put (Q1); Put (Q2); Put (D1);
      Put (A1 (1)); Put (A1 (2)); Put (A2 (2));
      Put (N1.C); Put (N1.B (2)); New_Line;
      Put (T1.S); Put (T2.S); Put (T2.S2); Put (T3.S); Put (T3.S2);
      Put (P1.all); Put (P2.all); Put (F1.S);
      Put (Boolean'Image (W1.S = Wide_String'(I'Wide_Image (X))
        and then W1.Z'Length = 4));
      New_Line;
      Free (P1);
      Free (P2);

      Q1 := (5, E'Image (Y));
      D1 := (4, O'Image (Z));
      A1 := (others => I'Image (X));
      N1 := (N1 with delta C => (2, I'Image (X)));
      T2 := (T1 with S2 => E'Image (Y));
      F1 := (3, O'Image (Z));
      Put (Q1); Put (D1); Put (A1 (2)); Put (N1.C); Put (T2.S2); Put (F1.S);
      Put_Q ((3, I'Image (X)));
      Put (Q'(3, I'Image (X)));
      Put (D'(4, I'Image (X)));
      Put (Make (X)); Put (Make_D (X)); New_Line;

      for K in 1 .. 2 loop
         Q1 := (K, (if K = 1 then I'Image (X) else "none"));
         Put (Q1);
         Put (String'(1 .. 2 => '-') & I'Image (X) & Img (X));
      end loop;
      New_Line;
   end Test;

   K  : Integer := 1;
   Vv : Vals;
   X  : I := 5;
   Y  : E;
   Z  : OH;

   procedure Show (Y : E; Z : OH) is
   begin
      Put_Line (E'Image (Y) & " " & OH'Image (Z));
   end Show;
begin
   Test (123, Bbbb, 456);
   Test (null, null, null);

   --  A component of another length

   begin
      declare
         Bad : constant Q := (3, I'Image (X));
      begin
         Put_Line ("no length check" & Bad.S);
      end;
   exception
      when Constraint_Error => Put_Line ("length check");
   end;

   Vv := (I'Value (Img (7)), E'Value (Img (null)), O'Succ (O'(4)),
          OH'Value ("high"));
   Put_Line (I'Image (Vv.A) & E'Image (Vv.B) & O'Image (Vv.C)
     & OH'Image (Vv.F));

   --  Enum_Val gives a value of an optional type, as Val does

   Y := E'Enum_Val (K);
   Z := OH'Enum_Val (K + 1);
   Show (Y, Z);
   Show (E'Enum_Val (K + 1), H'Enum_Val (K + 6));
   Vv := (null, E'Enum_Val (K - 1), null, OH'Enum_Val (K + 6));
   Show (Vv.B, Vv.F);
   Y := (if K = 1 then E'Enum_Val (K) else null);
   Show (Y, null);
   begin
      Y := E'Enum_Val (K + 2);
      Put_Line ("no check");
   exception
      when Constraint_Error => Put_Line ("CE");
   end;
end Opt_Type_Attr_Agg;

--  TEST: run -gnatX0 -gnata -gnatws
--  VALGRIND
--  MEMCHECK: both
--  OUTPUT:  123 456BBBB 123BBBB 123BBBB 456
--  OUTPUT:  123 123BBBB 123 456 123 123 123TRUE
--  OUTPUT: BBBB 456 123 123BBBB 456 123 123 123 123 123
--  OUTPUT:  123-- 123 123none-- 123 123
--  OUTPUT: NULLNULLNULLNULLNULLNULLNULLNULL
--  OUTPUT: NULLNULLNULLNULLNULLNULLNULLNULLTRUE
--  OUTPUT: NULLNULLNULLNULLNULLNULLNULLNULLNULLNULLNULL
--  OUTPUT: NULL--NULLNULLnone--NULLNULL
--  OUTPUT: length check
--  OUTPUT:  7NULL 5HIGH
--  OUTPUT: BBBB LOW
--  OUTPUT: CCCC HIGH
--  OUTPUT: AAAA HIGH
--  OUTPUT: BBBB NULL
--  OUTPUT: CE
--  TEST: run -gnatX0 -O2 -gnatn -gnatws
--  VALGRIND
--  MEMCHECK: both
--  OUTPUT:  123 456BBBB 123BBBB 123BBBB 456
--  OUTPUT:  123 123BBBB 123 456 123 123 123TRUE
--  OUTPUT: BBBB 456 123 123BBBB 456 123 123 123 123 123
--  OUTPUT:  123-- 123 123none-- 123 123
--  OUTPUT: NULLNULLNULLNULLNULLNULLNULLNULL
--  OUTPUT: NULLNULLNULLNULLNULLNULLNULLNULLTRUE
--  OUTPUT: NULLNULLNULLNULLNULLNULLNULLNULLNULLNULLNULL
--  OUTPUT: NULL--NULLNULLnone--NULLNULL
--  OUTPUT: length check
--  OUTPUT:  7NULL 5HIGH
--  OUTPUT: BBBB LOW
--  OUTPUT: CCCC HIGH
--  OUTPUT: AAAA HIGH
--  OUTPUT: BBBB NULL
--  OUTPUT: CE
