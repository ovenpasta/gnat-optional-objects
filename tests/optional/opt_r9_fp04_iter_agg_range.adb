--  review 8 fp04: iterated aggregate over X.A'Range whose component calls a
--  function that replaces X: Constraint_Error (index check), no false
--  Program_Error.
--  (source: tools/review8/a/fp04_iter_agg_range.adb)

pragma Extensions_Allowed (All_Extensions);
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Fp04_Iter_Agg_Range is
   type Arr is array (Positive range <>) of Integer;
   type R (N : Natural) is record
      A : Arr (1 .. N) := (others => 3);
   end record;
   X : null or R := R'(N => 500, others => <>);
   Y : Arr (1 .. 500) := (others => 0);
   B : Boolean;
   V : Integer := 0;
   Count : Integer := 0;
   procedure Kill is
   begin
      Count := Count + 1;
      if Count = 3 then
         X := R'(N => 1, others => <>);
      end if;
   end Kill;
   function Check (E : Integer) return Boolean is begin Kill; return E = 3; end Check;
   function Fn (A, E : Integer) return Integer is begin Kill; return A + E; end Fn;
   function Sum (A : Arr; K : Integer) return Integer is
      S : Integer := K;
   begin
      for E of A loop S := S + E; end loop;
      return S;
   end Sum;
begin
   Y := (for I in X.A'Range => Fn (X.A (I), 1));
   Put_Line ("no exception" & V'Image);
exception
   when Constraint_Error => Put_Line ("CE");
   when Program_Error => Put_Line ("PE");
end Opt_R9_Fp04_Iter_Agg_Range;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: CE
