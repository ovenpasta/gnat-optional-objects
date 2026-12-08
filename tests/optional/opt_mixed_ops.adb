--  Step 3.4, rough edges: an optional object as an operand where the value
--  of its designated type is needed. Equality and inequality between an
--  optional object and a value of the designated type, in both operand
--  orders (False / True when the object is null, otherwise the equality of
--  the values, a user-defined primitive "=" included, each operand
--  evaluated once); concatenation, relational and logical operators with
--  optional array operands, slices and array conversions (the value, with
--  an access check: Constraint_Error when null).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Mixed_Ops is
   type Id is new Integer;
   type Id_Array is array (Positive range <>) of Id;
   type Id_Array2 is array (Positive range <>) of Id;
   type Bits is array (1 .. 4) of Boolean;

   type Handle is record
      Index      : Integer;
      Generation : Natural;
   end record;
   function "=" (L, R : Handle) return Boolean is (L.Index = R.Index);
   --  (user-defined: the generation is ignored)

   Calls : Natural := 0;

   function Get (I : Integer) return null or Handle is
   begin
      Calls := Calls + 1;
      if I = 0 then
         return null;
      end if;
      return Handle'(I, 7);
   end Get;

   function Mk (I : Integer) return Handle is
   begin
      Calls := Calls + 10;
      return Handle'(I, 8);
   end Mk;

   function Img (B : Boolean) return String is (if B then "T" else "F");

   First : null or Handle;
   H     : constant Handle := (1, 0);
   E     : null or Id_Array := Id_Array'(1, 2);
   N     : null or Id_Array;
   S     : null or String := "abc";
   B     : null or Bits := Bits'(True, False, True, False);

begin
   --  Mixed equality, both orders, null and not null

   Put_Line (Img (First = H) & Img (H = First) & Img (First /= H)
             & Img (H /= First));
   First := Handle'(1, 5);
   Put_Line (Img (First = H) & Img (H = First) & Img (First /= H)
             & Img (H /= First));
   First := Handle'(2, 0);
   Put_Line (Img (First = H) & Img (H = First) & Img (First /= H)
             & Img (H /= First));

   --  Each operand is evaluated once, also when the optional is null

   Put_Line (Img (Get (3) = Mk (3)) & Img (Mk (4) /= Get (0)) & Calls'Image);

   --  In conditions, loops and short circuits

   if First /= null and then First = Handle'(2, 9) then
      Put_Line ("found");
   end if;

   declare
      K : Integer := 0;
   begin
      while First /= Handle'(5, 0) loop
         K := K + 1;
         First := Handle'(First.Index + 1, 0);
      end loop;
      Put_Line ("steps" & K'Image);
   end;

   --  Arrays and strings

   Put_Line (Img (N = Id_Array'(1, 2)) & Img (E = Id_Array'(1, 2))
             & Img (E /= (1, 3)) & Img ((1, 2) = E));
   Put_Line (Img (S = "abc") & Img ("abd" = S) & Img (S /= "abc"));

   --  Concatenation, slices, conversions

   declare
      C1 : constant Id_Array  := E & 4;
      C2 : constant Id_Array  := 4 & E & E;
      C3 : constant Id_Array2 := Id_Array2 (E);
      C4 : constant Id_Array  := E (2 .. 2) & E (1 .. 1);
   begin
      Put_Line (C1'Length'Image & C2'Length'Image & C3 (2)'Image
                & C4 (C4'First)'Image);
      Put_Line (S & "!" & S (2 .. 3) & S);
   end;

   while E /= Id_Array'(1, 2, 3, 4) loop
      E := E & Id (E'Length + 1);
   end loop;
   Put_Line ("grown" & E'Length'Image);

   --  Relational and logical operators

   Put_Line (Img (S < "abd") & Img (S >= "abc") & Img (E > Id_Array'(1, 2))
             & Img ("ab" < S));
   declare
      NB : constant Bits := not B;
      AB : constant Bits := B and Bits'(others => True);
   begin
      Put_Line (Img (NB (1)) & Img (NB (2)) & Img (AB (3))
                & Img (Bits'(B xor B) (1)));
   end;

   --  Null operands: Constraint_Error

   begin
      Put_Line (Img (N < E));
   exception
      when Constraint_Error => Put_Line ("CE <");
   end;

   begin
      declare
         C : constant Id_Array := N & 1;
      begin
         Put_Line (C'Length'Image);
      end;
   exception
      when Constraint_Error => Put_Line ("CE &");
   end;

   begin
      declare
         C : constant Id_Array2 := Id_Array2 (N);
      begin
         Put_Line (C'Length'Image);
      end;
   exception
      when Constraint_Error => Put_Line ("CE conversion");
   end;
end Opt_Mixed_Ops;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: FFTT
--  OUTPUT: TTFF
--  OUTPUT: FFTT
--  OUTPUT: TT 22
--  OUTPUT: found
--  OUTPUT: steps 3
--  OUTPUT: FTTT
--  OUTPUT: TFF
--  OUTPUT:  3 5 2 2
--  OUTPUT: abc!bcabc
--  OUTPUT: grown 4
--  OUTPUT: TTTT
--  OUTPUT: FTTF
--  OUTPUT: CE <
--  OUTPUT: CE &
--  OUTPUT: CE conversion

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: FFTT
--  OUTPUT: TTFF
--  OUTPUT: FFTT
--  OUTPUT: TT 22
--  OUTPUT: found
--  OUTPUT: steps 3
--  OUTPUT: FTTT
--  OUTPUT: TFF
--  OUTPUT:  3 5 2 2
--  OUTPUT: abc!bcabc
--  OUTPUT: grown 4
--  OUTPUT: TTTT
--  OUTPUT: FTTF
--  OUTPUT: CE <
--  OUTPUT: CE &
--  OUTPUT: CE conversion

--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT-LINE: rejected: 0
