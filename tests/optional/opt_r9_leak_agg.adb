--  review 8 leak_agg2: a component of the aggregate of the value of an
--  optional object raises: the calls are made before the block is allocated
--  (no leak).
--  (source: tools/review8/fg/repro/leak_agg/leak_agg2.adb)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Leak_Agg is
   type Rec is record
      S : String (1 .. 64) := (others => 'a');
      N : Integer := 7;
   end record;
   function F return Integer is
   begin
      raise Constraint_Error with "from F";
      return 1;
   end F;
   X : null or Rec;
begin
   begin
      declare
         Y : null or Rec := (S => (others => 'b'), N => F);
      begin
         null;
      end;
   exception
      when Constraint_Error => Put_Line ("CE handled 1");
   end;
   begin
      X := Rec'(S => (others => 'b'), N => F);
   exception
      when Constraint_Error => Put_Line ("CE handled 2");
   end;
   begin
      X := (S => (others => 'b'), N => F);
   exception
      when Constraint_Error => Put_Line ("CE handled 3");
   end;
end Opt_R9_Leak_Agg;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: CE handled 1
--  OUTPUT: CE handled 2
--  OUTPUT: CE handled 3

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: CE handled 1
--  OUTPUT: CE handled 2
--  OUTPUT: CE handled 3
