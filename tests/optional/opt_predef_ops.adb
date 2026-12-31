--  Predefined operators with scalar optionals as operands: the operator and
--  the result are those of the program without null (AI22-0152-1, 4.5)

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Predef_Ops is
   type Small is range -100 .. 100;
   type Bits is mod 13;
   type Fix is delta 0.25 range -50.0 .. 50.0;
   type Color is (Red, Green, Blue);
   type Num is null or range 0 .. 50;
   Three : constant := 3;

   X : null or Integer := 7;
   Y : null or Integer := -2;
   K : Integer := 5;
   F : null or Float := 1.5;
   B : null or Bits := 10;
   Q : null or Fix := 2.5;
   P : null or Boolean := True;
   C : null or Color := Green;
   S : null or Small := 100;
   N : Num := 20;
   R : Boolean;

   Calls : Natural := 0;

   function Get (V : null or Integer) return null or Integer is
   begin
      Calls := Calls + 1;
      return V;
   end Get;

   --  Overloaded on the result type

   function Ov (V : Integer) return null or Integer is (V);
   function Ov (V : Integer) return Float is (Float (V));

   generic
      I : Integer;
   package G is
      function Mix (A, B : null or Integer) return null or Integer
      is (A * B + I)
      with Pre  => A > B,
           Post => Mix'Result - I = A * B;
   end G;

   package H is new G (4);

   procedure Put (V : null or Integer) is
   begin
      Put (Integer'Image (Integer (V)));
   end Put;

begin
   Put (X + Y); Put (X - K); Put (3 * X); Put (X / Y); Put (X mod Y);
   Put (X rem 4); Put (X ** 2); Put (2 ** X); Put (-X); Put (+Y);
   Put (abs Y); Put (X + Three); New_Line;

   X := X + 1;
   K := K * X;
   Put (X); Put (K);
   Put (X + Y * K - X / 2 + (X - Y) * (K + X) mod 5); New_Line;

   Put_Line (Boolean'Image (X < Y) & Boolean'Image (X <= 8)
             & Boolean'Image (K > X) & Boolean'Image (Y >= Y)
             & Boolean'Image (F < 1.0) & Boolean'Image (C < Blue)
             & Boolean'Image (N > 3) & Boolean'Image (X + Y = 6));

   F := F * F + 0.75;
   F := F ** 2 / 3.0;
   Put (Integer (F));
   B := (B and 7) xor (not B);
   B := B + 12;
   Put (Integer (B));
   Q := Q * Q + Fix (Q / 2.0);
   Q := Q * 2 - Q * X / 8;
   Put (Integer (Q * Q));
   N := N + 5;
   N := 2 * N;
   Put (Integer (N)); New_Line;

   R := P and not P;
   P := (R or (X < Y)) xor P;
   Put_Line (R'Image & Boolean'Image (P = True));

   Put (Get (X) + Get (Y)); Put (Calls); New_Line;

   Put (Ov (3) + 1); Put (Ov (3) * X); R := Ov (2) < Integer'(3);
   P := Ov (2) < 3;
   Put_Line (R'Image & Boolean'Image (P = True));

   Put (Standard."+" (X, 1)); Put ("*" (X, Y)); Put ("-" (X));
   Put (H.Mix (X, Y)); New_Line;

   --  The checks are those of the plain program

   begin
      S := S + 1;
      Put_Line ("no check");
   exception
      when Constraint_Error => Put_Line ("range");
   end;

   begin
      N := N + 1;
      Put_Line ("no check");
   exception
      when Constraint_Error => Put_Line ("range");
   end;

   begin
      X := X / (Y + 2);
      Put_Line ("no check");
   exception
      when Constraint_Error => Put_Line ("division");
   end;

   if X > Y and not (K < X) then
      Put_Line ("if");
   end if;

   while X > 0 loop
      X := X - 3;
   end loop;
   Put (X); New_Line;
end Opt_Predef_Ops;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  5 2 21-3-1 3 49 128-7-2 2 10
--  OUTPUT:  8 40-76
--  OUTPUT: FALSETRUETRUETRUEFALSETRUETRUETRUE
--  OUTPUT:  3 12 56 50
--  OUTPUT: FALSETRUE
--  OUTPUT:  6 2
--  OUTPUT:  4 24TRUETRUE
--  OUTPUT:  9-16-8-12
--  OUTPUT: range
--  OUTPUT: range
--  OUTPUT: division
--  OUTPUT: if
--  OUTPUT: -1
