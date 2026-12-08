--  Interference check (pins), review4/s/s08.adb: stale pointer from if,
--  declare and case expressions, operators and memberships.

--  Variants of the stale-pointer read: if expression, declare expression,
--  operator "=" with case expression, membership, Cnt with plain name.
with Ada.Text_IO; use Ada.Text_IO; with Ada.Exceptions;
procedure Opt_Pin_Stale_Cond is
   type Node is record
      Name : String (1 .. 8) := (others => 'n');
      Left : null or Node;
   end record;
   X, D1, D2, D3 : null or Node;
   Y : Node;
   K : Integer := 1;
   C : Boolean := True;
   function Repl_I return Integer is
   begin
      X := null;
      D1 := Node'(Name => "DDDDDDDD", Left => null);
      D2 := Node'(Name => "EEEEEEEE", Left => null);
      D3 := Node'(Name => "FFFFFFFF", Left => null);
      return 0;
   end Repl_I;
   function Cnt (S : String; Dummy : Integer) return String is (S);
   function Cnt2 (Dummy : Integer; S : String) return String is (S);
begin
   for T in 1 .. 8 loop
      X := Node'(Name => "rrrrrrrr", Left => Node'(Name => "aaaaaaaa", Left => null));
      begin
         case T is
            when 1 => Put_Line ("1: " & Cnt ((if C then X.Left.Name else Y.Name), Repl_I));
            when 2 => Put_Line ("2: " & Cnt ((declare Z : constant Integer := 0; begin X.Left.Name), Repl_I));
            when 3 => Put_Line ("3: " & Cnt2 (Repl_I, (if C then X.Left.Name else Y.Name)));
            when 4 => Put_Line ("4: " & Cnt (X.Left.Name, Repl_I));
            when 5 => Put_Line ("5: " & Boolean'Image ((if C then X.Left.Name else Y.Name) = "EEEEEEEE" and Repl_I = 0));
            when 6 => Put_Line ("6: " & Boolean'Image (Repl_I = 0 and (if C then X.Left.Name else Y.Name) = "EEEEEEEE"));
            when 7 => Put_Line ("7: " & Boolean'Image (Repl_I = 0 and (case K is when 1 => X.Left.Name, when others => Y.Name) = "EEEEEEEE"));
            when others => Put_Line ("8: " & Cnt ((case K is when 1 => X.Left.Name (1 .. 4), when others => Y.Name (1 .. 4)), Repl_I));
         end case;
      exception when E : others => Put_Line (T'Image & " exc " & Ada.Exceptions.Exception_Information (E));
      end;
      D1 := null; D2 := null; D3 := null;
   end loop;
   X := null;
end Opt_Pin_Stale_Cond;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  2 exc raised CONSTRAINT_ERROR : opt_pin_stale_cond.adb:32 access check failed
--  OUTPUT:
--  OUTPUT:  3 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  4 exc raised CONSTRAINT_ERROR : opt_pin_stale_cond.adb:34 access check failed
--  OUTPUT:
--  OUTPUT:  5 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  6 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  7 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  8 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  2 exc raised CONSTRAINT_ERROR : opt_pin_stale_cond.adb:32 access check failed
--  OUTPUT:
--  OUTPUT:  3 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  4 exc raised CONSTRAINT_ERROR : opt_pin_stale_cond.adb:34 access check failed
--  OUTPUT:
--  OUTPUT:  5 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  6 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  7 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  8 exc raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
