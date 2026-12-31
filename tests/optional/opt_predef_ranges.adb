--  Bounds of ranges and indexes that are scalar optionals: the value is
--  converted to the type of the range or of the index, null raises
--  Constraint_Error (AI22-0152-1, 3.5(9))

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Predef_Ranges is
   type Color is (Red, Green, Blue);

   One   : null or Integer := 1;
   Three : null or Integer := 3;
   None  : null or Integer;
   C     : null or Color := Blue;
   S     : String := "abcdef";
   A     : array (Color) of Integer := (10, 20, 30);
   M     : array (1 .. 3, 1 .. 3) of null or Integer :=
     (others => (others => 1));
   Calls : Natural := 0;

   function Get (V : null or Integer) return null or Integer is
   begin
      Calls := Calls + 1;
      return V;
   end Get;

   procedure Loops (Lo, Hi : null or Integer) is
   begin
      for I in Lo .. Hi loop
         Put (I'Image);
      end loop;

      for I in reverse 1 .. Hi loop
         Put (I'Image);
      end loop;

      for I in Natural range Get (Lo) .. 2 loop
         Put (I'Image);
      end loop;

      New_Line;
   exception
      when Constraint_Error => Put_Line (" null bound");
   end Loops;

   procedure Slices (Lo, Hi : null or Integer) is
      subtype T is Integer range 1 .. Hi;
      L : constant String (Lo .. Hi) := (others => '*');
   begin
      Put (S (Lo .. Hi) & S (2 .. Hi) & L & T'Last'Image);
      S (Lo .. 2) := "xy";
      S (Hi) := S (Lo);
      S (Hi + 1) := 'z';
      Put_Line (S);
   end Slices;

   procedure Index (I : null or Integer) is
   begin
      S (Get (I)) := '!';
      Put_Line (S (I) & S);
   exception
      when Constraint_Error => Put_Line ("index");
   end Index;

begin
   Loops (One, Three);
   Loops (None, Three);
   Loops (One, None);
   Slices (One, Three);

   begin
      Slices (One, None);
   exception
      when Constraint_Error => Put_Line ("null constraint");
   end;

   Index (4);
   Index (7);
   Index (null);

   A (C) := A (C) + A (Red);
   M (Three, One) := M (One, Three) + Three;
   Put_Line (A (Blue)'Image & Integer'Image (Integer (M (3, 1))));

   for X in Red .. C loop
      Put (X'Image & " ");
   end loop;

   Put_Line (Calls'Image);
end Opt_Predef_Ranges;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  1 2 3 3 2 1 1 2
--  OUTPUT:  null bound
--  OUTPUT:  null bound
--  OUTPUT: abcbc*** 3xyxzef
--  OUTPUT: null constraint
--  OUTPUT: !xyx!ef
--  OUTPUT: index
--  OUTPUT: index
--  OUTPUT:  40 4
--  OUTPUT: RED GREEN BLUE  4
