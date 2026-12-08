--  Interference check (pins), review7 A2: a declare expression gets the
--  region of the construct that contains it (the scope of the declare
--  expression is open while its dereferences are analyzed): in an
--  assignment, a condition, an actual, a return statement and an
--  expression function. The callee releases the owner of its by-reference
--  actual: Program_Error, X unchanged.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Declare_Expr_Region is
   type Rec is record
      S : String (1 .. 64) := (others => 'a');
   end record;
   X : null or Rec;

   function F (S : String) return Integer is
   begin
      X := null;
      return Character'Pos (S (S'First));
   end F;

   procedure Show (V : Integer) is
   begin
      Put_Line (V'Image);
   end Show;

   function G return Integer is
   begin
      return (declare C : constant Integer := F (X.S); begin C + 1);
   end G;

   function H return Integer is
     (declare C : constant Integer := F (X.S); begin C + 2);

   V : Integer;
begin
   for N in 1 .. 5 loop
      X := (S => (others => 'a'));
      begin
         case N is
            when 1 =>
               V := (declare C : constant Integer := F (X.S); begin C);
            when 2 =>
               if (declare C : constant Integer := F (X.S); begin C > 0) then
                  V := 0;
               end if;
            when 3 =>
               Show ((declare C : constant Integer := F (X.S); begin C));
            when 4 =>
               V := G;
            when others =>
               V := H;
         end case;
         Put_Line (N'Image & " no exception");
      exception
         when Program_Error =>
            Put_Line (N'Image & " PE ok, X kept: "
                      & Boolean'Image (X /= null));
      end;
   end loop;
end Opt_Pin_Declare_Expr_Region;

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
