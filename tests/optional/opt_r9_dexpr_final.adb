--  review 8 d23 dx1: declare expression with a constant of an optional type
--  (finalization at the end of the expression).
--  (source: tools/review8/fg/repro/d23/dx1.adb)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Dexpr_Final is
   type Readings is array (1 .. 5) of Integer;
   type Sensor is record
      Data   : Readings := (others => 1);
      Backup : null or Sensor;
   end record;
   subtype Opt is null or Sensor;
   function Mean (R : Readings) return Integer is (R (1));
   B : Opt := (Data => (others => 7), Backup => null);
begin
   Put_Line ("sum:" & Integer'Image
     (declare
        A : constant Opt := B;
      begin
        (if A = null then 0 else Mean (A.Data))));
end Opt_R9_Dexpr_Final;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: sum: 7
