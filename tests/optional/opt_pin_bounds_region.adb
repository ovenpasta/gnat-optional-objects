--  Interference check (pins), review7 A3: a bound of a for loop (forward
--  and reverse), of a subtype or of an array type, computed by a call with
--  a by-reference actual that is a part of an optional object: the bound is
--  captured in a constant declaration, which is the region. The callee
--  releases the owner: Program_Error, X unchanged.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Bounds_Region is
   type Rec is record
      S : String (1 .. 64) := (others => 'a');
   end record;
   X : null or Rec;

   function F (S : String) return Integer is
   begin
      X := null;
      return Character'Pos (S (S'First)) - 90;
   end F;

   Total : Integer := 0;
begin
   for N in 1 .. 5 loop
      X := (S => (others => 'a'));
      begin
         case N is
            when 1 =>
               for I in 1 .. F (X.S) loop
                  Total := Total + I;
               end loop;
            when 2 =>
               for I in reverse F (X.S) .. 10 loop
                  Total := Total + I;
               end loop;
            when 3 =>
               declare
                  subtype S is Integer range 1 .. F (X.S);
               begin
                  Total := Total + S'Last;
               end;
            when 4 =>
               declare
                  type A is array (1 .. F (X.S)) of Integer;
                  V : constant A := (others => 1);
               begin
                  Total := Total + V'Length;
               end;
            when others =>
               for I in F (X.S) .. F (X.S) loop
                  Total := Total + I;
               end loop;
         end case;
         Put_Line (N'Image & " no exception");
      exception
         when Program_Error =>
            Put_Line (N'Image & " PE ok, X kept: "
                      & Boolean'Image (X /= null));
      end;
   end loop;
end Opt_Pin_Bounds_Region;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 PE ok, X kept: TRUE
--  OUTPUT:  2 PE ok, X kept: TRUE
--  OUTPUT:  3 PE ok, X kept: TRUE
--  OUTPUT:  4 PE ok, X kept: TRUE
--  OUTPUT:  5 PE ok, X kept: TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 PE ok, X kept: TRUE
--  OUTPUT:  2 PE ok, X kept: TRUE
--  OUTPUT:  3 PE ok, X kept: TRUE
--  OUTPUT:  4 PE ok, X kept: TRUE
--  OUTPUT:  5 PE ok, X kept: TRUE
