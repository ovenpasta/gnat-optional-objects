--  An overloaded function that returns an optional object where a value is
--  expected; the calls that are legal without this conversion keep their
--  meaning

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Overload is
   type T is range 1 .. 100;
   type S is record
      A : Integer;
   end record;
   type U is record
      B : Integer;
   end record;
   type C is (A1, B1);

   Calls : Natural := 0;

   function H return null or T is
   begin
      Calls := Calls + 1;
      return 7;
   end H;

   function H return null or Boolean is
   begin
      Calls := Calls + 1;
      return True;
   end H;

   function H return null or S is
   begin
      Calls := Calls + 1;
      return S'(A => 11);
   end H;

   function H return null or U is
   begin
      Calls := Calls + 1;
      return U'(B => 12);
   end H;

   function K (X : Integer) return null or T is (T (X));
   function K (X : Integer) return null or S is (S'(A => X));
   function K (X : Integer) return C is (B1);

   function Z return null or T is (null);
   function Z return null or S is (null);

   function R1 return T is (H);
   function R2 return S is
   begin
      return H;
   end R2;

   procedure P (X : T; Y : S := (A => 0)) is
   begin
      Put_Line ("P" & X'Image & Y.A'Image);
   end P;

   procedure Q (X : T) is
   begin
      Put_Line ("Q T" & X'Image);
   end Q;

   procedure Q (X : Boolean; I : Integer) is
   begin
      Put_Line ("Q Boolean " & X'Image);
   end Q;

   --  Legal without the conversion of an overloaded actual

   procedure V (X : null or T) is
   begin
      Put_Line ("V optional");
   end V;

   procedure V (X : T) is
   begin
      Put_Line ("V T");
   end V;

   procedure W (X : T; Y : C) is
   begin
      Put_Line ("W C");
   end W;

   procedure W (X : T; Y : T) is
   begin
      Put_Line ("W T");
   end W;

   A   : T := H;
   B   : S := H;
   D   : U := H;
   Opt : null or T := 9;
begin
   Put_Line (A'Image & B.A'Image & D.B'Image & Calls'Image);
   P (H);
   P (Y => H, X => H);
   P (K (3), K (4));
   Q (H);
   Q (H, 1);
   V (H);
   W (Opt, K (2));
   Put_Line (R1'Image & R2.A'Image);
   A := K (6);
   B := K (8);
   Put_Line (A'Image & B.A'Image);

   if H then
      Put_Line ("if");
   end if;

   begin
      A := Z;
      Put_Line ("no exception");
   exception
      when Constraint_Error => Put_Line ("CE" & A'Image);
   end;

   begin
      B := Z;
      Put_Line ("no exception");
   exception
      when Constraint_Error => Put_Line ("CE" & B.A'Image);
   end;
end Opt_Scalar_Overload;

--  TEST: run -gnatX0
--  OUTPUT:  7 11 12 3
--  OUTPUT: P 7 0
--  OUTPUT: P 7 11
--  OUTPUT: P 3 4
--  OUTPUT: Q T 7
--  OUTPUT: Q Boolean TRUE
--  OUTPUT: V optional
--  OUTPUT: W C
--  OUTPUT:  7 11
--  OUTPUT:  6 8
--  OUTPUT: if
--  OUTPUT: CE 6
--  OUTPUT: CE 8

--  TEST: run -gnatX0 -O2
--  OUTPUT:  7 11 12 3
--  OUTPUT: P 7 0
--  OUTPUT: P 7 11
--  OUTPUT: P 3 4
--  OUTPUT: Q T 7
--  OUTPUT: Q Boolean TRUE
--  OUTPUT: V optional
--  OUTPUT: W C
--  OUTPUT:  7 11
--  OUTPUT:  6 8
--  OUTPUT: if
--  OUTPUT: CE 6
--  OUTPUT: CE 8

--  TEST: run -gnatX0 -gnatVa
--  OUTPUT:  7 11 12 3
--  OUTPUT: P 7 0
--  OUTPUT: P 7 11
--  OUTPUT: P 3 4
--  OUTPUT: Q T 7
--  OUTPUT: Q Boolean TRUE
--  OUTPUT: V optional
--  OUTPUT: W C
--  OUTPUT:  7 11
--  OUTPUT:  6 8
--  OUTPUT: if
--  OUTPUT: CE 6
--  OUTPUT: CE 8
