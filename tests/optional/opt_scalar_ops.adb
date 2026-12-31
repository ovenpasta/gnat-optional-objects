--  Predefined operators with scalar optionals, on either side and in call
--  notation: the operands are the values

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Scalar_Ops is
   type Fx is delta 0.25 range -10.0 .. 10.0;
   type M is mod 8;
   type T is null or range 1 .. 5;
   type E is range 1 .. 100;

   function "**" (A : null or E; B : null or Integer) return null or E is (5);
   --  Does not apply to the operator of Integer below

   X  : null or Integer := 3;
   Y  : null or Integer := 5;
   K  : Integer := 20;
   F  : null or Float := 1.5;
   G  : Float := 2.0;
   Q  : null or Fx := 1.5;
   H  : Fx := 2.0;
   Md : null or M := 5;
   Z  : M := 6;
   B  : null or Boolean := True;
   C  : null or Boolean := False;
   P  : Boolean := False;
   W  : null or Natural := 4;
   V  : T := 2;

   procedure Put (I : Integer);
   procedure Put (O : Boolean);

   procedure Put (I : Integer) is
   begin
      Put (I'Image);
   end Put;

   procedure Put (O : Boolean) is
   begin
      Put (if O then " T" else " F");
   end Put;

begin
   Put (K + X);
   Put (K - X);
   Put (K * X);
   Put (K / X);
   Put (K mod X);
   Put (K rem X);
   Put (K ** X);
   Put (X ** 4);
   Put (X ** 2);
   Put (2 ** X);
   Put (X + Y);
   Put (X + 1);
   Put (1 - X);
   Put (-X);
   Put (+X);
   Put (abs X);
   New_Line;

   G := G * F;
   Put (Integer (G * 10.0));
   G := F + 1.0;
   Put (Integer (G * 10.0));
   H := Fx (H * Q);
   Put (Integer (H * 4));
   H := H + Q;
   Put (Integer (H * 4));
   H := Q * 2;
   Put (Integer (H * 4));
   H := X * Q;
   Put (Integer (H * 4));
   New_Line;

   Put (K < X);
   Put (X <= K);
   Put (K > X);
   Put (X >= Y);
   Put (X < 4);
   Put (F > 0.0);
   Z := Z and Md;
   Put (Integer (Z));
   Z := not Md;
   Put (Integer (Z));
   Put (B and P);
   Put (P or B);
   Put (B xor C);
   Put (not B);
   New_Line;

   Put (Standard."+" (K, X));
   Put (Standard."<" (K, X));
   Put (Standard."-" (X));
   Put ("*" (K, X));
   Put ("not" (B));
   Put ("and" (P, B));
   New_Line;

   --  Null or S, S a scalar subtype

   W := W + 1;
   Put (Integer (W));
   Put (W < 2);
   Put (-W);
   W := abs W;
   Put (Integer (W));

   --  A type declared with a null inclusion

   V := V + 1;
   Put (Integer (V));
   Put (V < 3);

   begin
      V := -V;
      Put_Line ("not raised");
   exception
      when Constraint_Error => Put_Line (" out of range");
   end;
end Opt_Scalar_Ops;

--  TEST: run -gnatX0
--  OUTPUT:  23 17 60 6 2 2 8000 81 9 8 8 4-2-3 3 3
--  OUTPUT:  30 25 12 18 12 18
--  OUTPUT:  F T T F T T 4 2 F T T F
--  OUTPUT:  23 F-3 60 F F
--  OUTPUT:  5 F-5 5 3 F out of range
