--  An optional object is not in use after a declaration whose initial value
--  is computed from a part of it, if the declared object is a scalar or an
--  array of scalars. (GNAT turns some of these declarations into renamings of
--  temporaries.) See opt_pin_decl_reference.adb for the other declarations.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Decl_Released is
   type Rec is record
      A : null or Natural;
      S : String (1 .. 3);
   end record;
   R, Q : null or Rec;

   function Id (X : Integer) return Integer is (X);
   function Fs (V : Integer) return String is (V'Image);

   function F (X : in out null or Integer; V : Integer) return Integer is
   begin
      X := V;
      return V;
   end F;

   procedure P1 is
      S : constant String := Integer'Image (F (R.A, Id (15))) & "a";
   begin
      R := null;
      Put_Line (S);
   end P1;

   procedure P2 is
      S : String :=
        Integer'Image (F (R.A, Id (1))) & Integer'Image (F (Q.A, Id (2)));
   begin
      R := null;
      Q := null;
      Put_Line (S);
   end P2;

   procedure P3 is
      S : constant String :=
        (if Id (1) = 1 then Integer'Image (F (R.A, Id (15))) else "a");
   begin
      R := null;
      Put_Line (S);
   end P3;

   procedure P4 is
      S : String := (if F (R.A, 2) = 1 then "aaa" else R.S);
   begin
      R := Rec'(2, "xyz");
      S (1) := 'u';
      Put_Line (S & R.S);
   end P4;

   procedure P5 is
      S : constant String :=
        (case F (R.A, 2) is when 2 => R.S, when others => Fs (F (Q.A, 5)));
   begin
      R := null;
      Q := null;
      Put_Line (S);
   end P5;

   procedure P6 is
      type Ints is array (Positive range <>) of Integer;
      function G (X : in out null or Integer) return Ints is ((F (X, 6), 7));
      T : constant Integer := F (Q.A, 6);
      A : constant Ints := G (R.A) & G (Q.A);
   begin
      R := null;
      Q := null;
      Put_Line (T'Image & A (4)'Image);
   end P6;

begin
   for K in 1 .. 6 loop
      R := Rec'(1, "abc");
      Q := Rec'(1, "def");
      case K is
         when 1 => P1;
         when 2 => P2;
         when 3 => P3;
         when 4 => P4;
         when 5 => P5;
         when others => P6;
      end case;
   end loop;
end Opt_Pin_Decl_Released;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT:  15a
--  OUTPUT:  1 2
--  OUTPUT:  15
--  OUTPUT: ubcxyz
--  OUTPUT: abc
--  OUTPUT:  6 7

--  TEST: run -gnatX0 -gnatws -O2 -gnata
--  OUTPUT:  15a
--  OUTPUT:  1 2
--  OUTPUT:  15
--  OUTPUT: ubcxyz
--  OUTPUT: abc
--  OUTPUT:  6 7
