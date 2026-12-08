--  review 8 fp02: the bounds of a subtype read from an optional object, then
--  the object replaced in the loop: Constraint_Error (index check), not a
--  rejection.
--  (source: tools/review8/a/fp02_subtype_bounds.adb)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Fp02_Subtype_Bounds is
   type Arr is array (Positive range <>) of Integer;
   type Mat is array (Positive range <>, Positive range <>) of Integer;
   type R (N : Natural) is record
      A : Arr (1 .. N) := (others => 0);
      M : Mat (1 .. N, 1 .. N) := (others => (others => 0));
      S : String (1 .. N) := (others => 's');
   end record;
   X : null or R := R'(N => 64, others => <>);
   Sum : Integer := 0;
   Count : Integer := 0;
   procedure Kill is
   begin
      Count := Count + 1;
      if Count = 3 then
         X := R'(N => 1, others => <>);
      end if;
   end Kill;
begin
   declare subtype ST is Integer range X.A'First .. X.A'Last; begin for I in ST loop Kill; X.A (I) := 1; end loop; end;
   Put_Line ("no exception");
exception
   when Constraint_Error => Put_Line ("CE");
   when Program_Error => Put_Line ("PE");
end Opt_R9_Fp02_Subtype_Bounds;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: CE
