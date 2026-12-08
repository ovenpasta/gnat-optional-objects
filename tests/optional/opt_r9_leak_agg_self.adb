--  review 8 leak_agg: X := (S => X.S, N => F) where F raises: no leak.
--  (source: tools/review8/fg/repro/leak_agg/leak_agg.adb)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Leak_Agg_Self is
   type Rec is record
      S : String (1 .. 64) := (others => 'a');
      N : Integer := 7;
   end record;
   X : null or Rec := (S => (others => 'a'), N => 7);
   function F return Integer is
   begin
      raise Constraint_Error with "from F";
      return 1;
   end F;
begin
   begin
      X := (S => X.S, N => F);
   exception
      when E : Constraint_Error => Put_Line ("CE handled");
   end;
   begin
      X := (S => (others => 'b'), N => F);
   exception
      when E : Constraint_Error => Put_Line ("CE handled 2");
   end;
   Put_Line ("X.N =" & X.N'Image);
end Opt_R9_Leak_Agg_Self;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: CE handled
--  OUTPUT: CE handled 2
--  OUTPUT: X.N = 7

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: CE handled
--  OUTPUT: CE handled 2
--  OUTPUT: X.N = 7
