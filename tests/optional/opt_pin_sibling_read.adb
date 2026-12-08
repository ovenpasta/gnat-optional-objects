--  Interference check (pins), review4/s/s05.adb: reads through a pointer
--  captured before a sibling call that releases or replaces the optional
--  object (operators, conditional expressions, aggregates, quantified
--  expression over a part, pinned during the loop). Program_Error where the
--  read is evaluated before the call, the new value otherwise; no invalid
--  access.

--  Try to read FREED memory through a pointer captured before a sibling call
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions;
procedure Opt_Pin_Sibling_Read is
   type Vec is array (1 .. 8) of Integer;
   type Node is record
      Name : String (1 .. 8) := (others => 'n');
      V    : Vec := (others => 0);
      Left : null or Node;
   end record;
   X : null or Node;
   Y : Node;
   C : Boolean := True;
   function Mk (Ch : Character) return Node is
     (Name => (others => Ch), V => (others => 1),
      Left => Node'(Name => (others => Ch), V => (others => 2), Left => null));
   function Repl_B return Boolean is
   begin
      X := Mk ('B');
      return True;
   end Repl_B;
   function Repl_I return Integer is
   begin
      X := Mk ('B');
      return 1;
   end Repl_I;
   function Repl_S return String is
   begin
      X := Mk ('B');
      return "!";
   end Repl_S;
   function Count (S : String) return Integer is
      N : Integer := 0;
   begin
      for Ch of S loop if Ch = 'A' then N := N + 1; end if; end loop;
      return N;
   end Count;
   B : Boolean;
   I : Integer;
begin
   for T in 1 .. 12 loop
      X := Mk ('A');
      begin
         case T is
            when 1 => Put_Line ("1 " & Repl_S & (if C then X.Left.Name else Y.Name));
            when 2 => Put_Line ("2 " & Integer'Image (Repl_I) & (if C then X.Left.Name else Y.Name));
            when 3 => B := Repl_B and (X.Left.Name in "AAAAAAAA" | "BBBBBBBB");
                      Put_Line ("3 " & B'Image);
            when 4 => I := Repl_I + Count (X.Left.Name); Put_Line ("4" & I'Image);
            when 5 => I := Repl_I + Count (if C then X.Left.Name else Y.Name); Put_Line ("5" & I'Image);
            when 6 => B := Repl_B and (X.Left.V = Y.V); Put_Line ("6 " & B'Image);
            when 7 => B := (X.Left.V = Y.V) and Repl_B; Put_Line ("7 " & B'Image);
            when 8 => B := Repl_B = (String'(case T is when 8 => X.Left.Name, when others => Y.Name) = "AAAAAAAA"); Put_Line ("8 " & B'Image);
            when 9 => declare Z : constant Node := (Name => X.Left.Name, V => (others => Repl_I), Left => null);
                      begin Put_Line ("9 " & Z.Name); end;
            when 10 => declare Z : constant Node := (V => (others => Repl_I), Name => X.Left.Name, Left => null);
                      begin Put_Line ("10 " & Z.Name); end;
            when 11 => I := Count ((if C then X.Left.Name else Y.Name) & Repl_S); Put_Line ("11" & I'Image);
            when others => B := (for some E of X.Left.Name => E = 'Z' or else not Repl_B); Put_Line ("12 " & B'Image);
         end case;
      exception
         when E : others => Put_Line (T'Image & " exc " & Ada.Exceptions.Exception_Name (E));
      end;
   end loop;
   X := null;
end Opt_Pin_Sibling_Read;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 exc PROGRAM_ERROR
--  OUTPUT: 2  1BBBBBBBB
--  OUTPUT: 3 TRUE
--  OUTPUT: 4 1
--  OUTPUT:  5 exc PROGRAM_ERROR
--  OUTPUT: 6 FALSE
--  OUTPUT:  7 exc PROGRAM_ERROR
--  OUTPUT:  8 exc PROGRAM_ERROR
--  OUTPUT:  9 exc PROGRAM_ERROR
--  OUTPUT:  10 exc PROGRAM_ERROR
--  OUTPUT:  11 exc PROGRAM_ERROR
--  OUTPUT:  12 exc PROGRAM_ERROR
--  (with -gnatVa, the left operand of "and" in 7 is captured for its
--  validity check before Repl_B is called: no interference)
--  OUTPUT-VA:  1 exc PROGRAM_ERROR
--  OUTPUT-VA: 2  1BBBBBBBB
--  OUTPUT-VA: 3 TRUE
--  OUTPUT-VA: 4 1
--  OUTPUT-VA:  5 exc PROGRAM_ERROR
--  OUTPUT-VA: 6 FALSE
--  OUTPUT-VA: 7 FALSE
--  OUTPUT-VA:  8 exc PROGRAM_ERROR
--  OUTPUT-VA:  9 exc PROGRAM_ERROR
--  OUTPUT-VA:  10 exc PROGRAM_ERROR
--  OUTPUT-VA:  11 exc PROGRAM_ERROR
--  OUTPUT-VA:  12 exc PROGRAM_ERROR

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 exc PROGRAM_ERROR
--  OUTPUT: 2  1BBBBBBBB
--  OUTPUT: 3 TRUE
--  OUTPUT: 4 1
--  OUTPUT:  5 exc PROGRAM_ERROR
--  OUTPUT: 6 FALSE
--  OUTPUT:  7 exc PROGRAM_ERROR
--  OUTPUT:  8 exc PROGRAM_ERROR
--  OUTPUT:  9 exc PROGRAM_ERROR
--  OUTPUT:  10 exc PROGRAM_ERROR
--  OUTPUT:  11 exc PROGRAM_ERROR
--  OUTPUT:  12 exc PROGRAM_ERROR
--  (with -gnatVa, the left operand of "and" in 7 is captured for its
--  validity check before Repl_B is called: no interference)
--  OUTPUT-VA:  1 exc PROGRAM_ERROR
--  OUTPUT-VA: 2  1BBBBBBBB
--  OUTPUT-VA: 3 TRUE
--  OUTPUT-VA: 4 1
--  OUTPUT-VA:  5 exc PROGRAM_ERROR
--  OUTPUT-VA: 6 FALSE
--  OUTPUT-VA: 7 FALSE
--  OUTPUT-VA:  8 exc PROGRAM_ERROR
--  OUTPUT-VA:  9 exc PROGRAM_ERROR
--  OUTPUT-VA:  10 exc PROGRAM_ERROR
--  OUTPUT-VA:  11 exc PROGRAM_ERROR
--  OUTPUT-VA:  12 exc PROGRAM_ERROR
