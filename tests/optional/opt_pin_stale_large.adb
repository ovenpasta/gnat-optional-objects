--  Interference check (pins), review4/s/s09.adb: stale pointer from an if or
--  declare expression of an unconstrained type, and a local optional object
--  released by a nested function (-O2 caches in registers).

--  Stale pointer from an if expression of an unconstrained/large type, and
--  from a declare expression; local optional with nested releasing
--  function at -O2 (register caching across the call).
with Ada.Text_IO; use Ada.Text_IO; with Ada.Exceptions;
procedure Opt_Pin_Stale_Large is
   type Node (L : Natural := 0) is record
      Name : String (1 .. L);
      Left : null or Node;
   end record;
   X, D1, D2 : null or Node;
   Y : Node (8);
   C : Boolean := True;
   function Repl_I return Integer is
   begin
      X := null;
      D1 := Node'(L => 8, Name => "DDDDDDDD", Left => null);
      D2 := Node'(L => 8, Name => "EEEEEEEE", Left => null);
      return 0;
   end Repl_I;
   procedure Local is
      Z : null or Node := Node'(L => 1, Name => "r", Left => Node'(L => 8, Name => "zzzzzzzz", Left => null));
      function Repl_Z return Integer is
      begin
         Z := null;
         D1 := Node'(L => 8, Name => "DDDDDDDD", Left => null);
         return 0;
      end Repl_Z;
   begin
      Put_Line ("local: " & Boolean'Image (Repl_Z = 0 and (if C then Z.Left.Name else Y.Name) = "DDDDDDDD"));
   exception when E : others => Put_Line ("local: " & Ada.Exceptions.Exception_Name (E));
   end Local;
begin
   for T in 1 .. 3 loop
      X := Node'(L => 1, Name => "r", Left => Node'(L => 8, Name => "aaaaaaaa", Left => null));
      begin
         case T is
            when 1 => Put_Line ("1: " & Boolean'Image (Repl_I = 0 and (if C then X.Left.Name else Y.Name) = "EEEEEEEE"));
            when 2 => Put_Line ("2: " & Boolean'Image (Repl_I = 0 and (declare N : constant Integer := 1; begin X.Left.Name) = "EEEEEEEE"));
            when others => Put_Line ("3: " & Boolean'Image (Repl_I = 0 and X.Left.Name = "EEEEEEEE"));
         end case;
      exception when E : others => Put_Line (T'Image & " " & Ada.Exceptions.Exception_Name (E));
      end;
      D1 := null; D2 := null;
   end loop;
   Local;
   X := null; D1 := null;
end Opt_Pin_Stale_Large;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 PROGRAM_ERROR
--  OUTPUT:  2 CONSTRAINT_ERROR
--  OUTPUT:  3 PROGRAM_ERROR
--  OUTPUT: local: PROGRAM_ERROR

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 PROGRAM_ERROR
--  OUTPUT:  2 CONSTRAINT_ERROR
--  OUTPUT:  3 PROGRAM_ERROR
--  OUTPUT: local: PROGRAM_ERROR
