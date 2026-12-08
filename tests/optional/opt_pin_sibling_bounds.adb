--  Interference check (pins), review4/s/s02.adb: sibling read of a string
--  component whose bounds are captured before a call that releases or
--  replaces the optional object: Program_Error (the call finds the block
--  pinned), or the value read before the call; no invalid access.

--  Sibling read with discriminant-dependent string component: captured
--  length/bounds before the call, data read after.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Sibling_Bounds is
   type Node (L : Natural := 0) is record
      Name : String (1 .. L) := (others => 'n');
      Left : null or Node;
   end record;
   X : null or Node;
   function Mk (C : Character; N : Natural) return Node is
     (L => 1, Name => (others => C),
      Left => Node'(L => N, Name => (others => C), Left => null));
   Big : constant := 4000;
   function Repl return String is
   begin
      X := Mk ('B', 1);    --  X.Left.Name now has length 1
      return "!";
   end Repl;
   function Nuke return String is
   begin
      X := null;
      return "!";
   end Nuke;
   function Repl_I return Integer is
   begin
      X := Mk ('B', 1);
      return 1;
   end Repl_I;
   B : Boolean;
   I : Integer;
begin
   for T in 1 .. 8 loop
      X := Mk ('A', Big);
      begin
         case T is
            when 1 => declare S : constant String := X.Left.Name & Repl;
                      begin Put_Line ("1 len" & S'Length'Image & " " & S (S'Last - 3 .. S'Last)); end;
            when 2 => B := X.Left.Name = Repl;
                      Put_Line ("2 " & B'Image);
            when 3 => B := X.Left.Name < Repl;
                      Put_Line ("3 " & B'Image);
            when 4 => Put_Line ("4 " & Integer'Image (X.Left.Name'Length + Repl'Length));
            when 5 => declare S : constant String := X.Left.Name (1 .. X.Left.L) & Repl;
                      begin Put_Line ("5 len" & S'Length'Image); end;
            when 6 => declare S : constant String := X.Left.Name & Nuke;
                      begin Put_Line ("6 len" & S'Length'Image); end;
            when 7 => B := X.Left.Name (Big) = 'A' and then Repl_I = 1; Put_Line ("7 " & B'Image);
            when others => declare S : constant String := X.Left.Name (2 .. Big) & Repl;
                      begin Put_Line ("8 len" & S'Length'Image & " " & S (S'Last - 3 .. S'Last)); end;
         end case;
      exception
         when E : others => Put_Line (T'Image & " exc");
      end;
   end loop;
   X := null;
end Opt_Pin_Sibling_Bounds;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 exc
--  OUTPUT:  2 exc
--  OUTPUT:  3 exc
--  OUTPUT:  4 exc
--  OUTPUT:  5 exc
--  OUTPUT:  6 exc
--  OUTPUT: 7 TRUE
--  OUTPUT:  8 exc

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 exc
--  OUTPUT:  2 exc
--  OUTPUT:  3 exc
--  OUTPUT:  4 exc
--  OUTPUT:  5 exc
--  OUTPUT:  6 exc
--  OUTPUT: 7 TRUE
--  OUTPUT:  8 exc
