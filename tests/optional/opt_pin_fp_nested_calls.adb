--  Review7 FP1 (soundness of the fix): the pins of the actual of a function
--  call with an elementary result are removed when it returns, but not
--  while another dereference sharing the slot is in an actual of an
--  enclosing call that has not returned yet: F (X.S, G (X.T)) still pins
--  X for the call of F, which releases X: Program_Error.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fp_Nested_Calls is
   type R is record
      S : String (1 .. 4) := "abcd";
      T : String (1 .. 4) := "efgh";
   end record;
   X : null or R := (others => <>);
   function G (S : String) return Integer is (S'Length);
   function F (S : String; N : Integer) return Integer is
   begin
      X := null;
      return Character'Pos (S (S'First)) + N;
   end F;
   V : Integer;
begin
   V := F (X.S, G (X.T));
   Put_Line (V'Image);
exception
   when Program_Error => Put_Line ("PE ok");
end Opt_Pin_Fp_Nested_Calls;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: PE ok

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: PE ok
