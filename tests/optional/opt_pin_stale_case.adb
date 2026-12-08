--  Interference check (pins), review4/s/s07.adb: stale pointer captured by a
--  case expression across a releasing call.

--  Print what a stale pointer (captured by a case expression) reads after
--  a sibling call released the storage and unrelated objects were allocated.
with Ada.Text_IO; use Ada.Text_IO; with Ada.Exceptions;
procedure Opt_Pin_Stale_Case is
   type Node is record
      Name : String (1 .. 8) := (others => 'n');
      Left : null or Node;
   end record;
   X, D1, D2, D3 : null or Node;
   Y : Node;
   K : Integer := 1;
   function Repl_I return Integer is
   begin
      X := null;
      D1 := Node'(Name => "DDDDDDDD", Left => null);
      D2 := Node'(Name => "EEEEEEEE", Left => null);
      D3 := Node'(Name => "FFFFFFFF", Left => null);
      return 0;
   end Repl_I;
   type Str_Acc_Free is array (1 .. 8) of Character;
   function Cnt (S : String; Dummy : Integer) return String is (S);
begin
   for T in 1 .. 3 loop
      X := Node'(Name => "rrrrrrrr", Left => Node'(Name => "aaaaaaaa", Left => null));
      begin
         case T is
            when 1 => Put_Line ("1: " & Integer'Image (Repl_I) & (case K is when 1 => X.Left.Name, when others => Y.Name));
            when 2 => Put_Line ("2: " & Cnt ((case K is when 1 => X.Left.Name, when others => Y.Name), Repl_I));
            when others => Put_Line ("3: " & Character'Val (48 + Repl_I) & (case K is when 1 => X.Left.Name, when others => Y.Name));
         end case;
      exception when E : others => Put_Line (T'Image & " exc " & Ada.Exceptions.Exception_Information (E));
      end;
      D1 := null; D2 := null; D3 := null;
   end loop;
   X := null;
end Opt_Pin_Stale_Case;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 exc raised CONSTRAINT_ERROR : opt_pin_stale_case.adb:30 access check failed
--  OUTPUT:
--  OUTPUT:  2 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  3 exc raised CONSTRAINT_ERROR : opt_pin_stale_case.adb:32 access check failed
--  OUTPUT:

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 exc raised CONSTRAINT_ERROR : opt_pin_stale_case.adb:30 access check failed
--  OUTPUT:
--  OUTPUT:  2 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  3 exc raised CONSTRAINT_ERROR : opt_pin_stale_case.adb:32 access check failed
--  OUTPUT:
