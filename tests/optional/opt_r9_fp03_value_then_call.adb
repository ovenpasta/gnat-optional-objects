--  review 8 FP3: V := Y.A (3) + FY (1, 1): the by-copy read is captured
--  before the call (one of the orders allowed).
--  (source: tools/review8/a/fp03_value_then_call.adb)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_R9_Fp03_Value_Then_Call is
   type R is record S : String (1 .. 1000) := (others => 's'); T : String (1 .. 1000) := (others => 't'); I : Integer := 3; end record;
   X : null or R := R'(others => <>);
   procedure Nuke is begin X := null; X := R'(S => (others => 'n'), T => (others => 'n'), I => 1); end Nuke;
   function F (A : String; B : Integer) return Integer is
   begin Nuke; return Character'Pos (A (A'First)) + Character'Pos (A (A'Last)) + B; end F;
   function FI (A : in out String; B : Integer) return Integer is
   begin Nuke; A (A'First) := 'w'; return Character'Pos (A (A'Last)) + B; end FI;
   function G (A : String) return Integer is (A'Length);
   function GN (A : String) return Integer is begin Nuke; return A'Length; end GN;
   function H (A : String) return String is (A (A'First .. A'First + 10));
   function Str (A : String; B : Integer) return String is
   begin Nuke; return A (A'First .. A'First + 5) & B'Image; end Str;
   type IA is array (1 .. 2000) of Integer;
   type R2 is record A : IA := (others => 5); T : String (1 .. 1000) := (others => 't'); end record;
   Y : null or R2 := R2'(others => <>);
   procedure NukeY is begin Y := null; Y := R2'(A => (others => 0), T => (others => 'x')); end NukeY;
   function FY (V : Integer; B : Integer) return Integer is begin NukeY; return V + B; end FY;
   function FYI (V : in out Integer; B : Integer) return Integer is begin NukeY; V := 7; return V + B; end FYI;
   V : Integer := 0;
begin

   V := Y.A (3) + FY (1, 1);

   Put_Line ("V =" & V'Image);
exception
   when Program_Error => Put_Line ("PE");
   when Constraint_Error => Put_Line ("CE");
end Opt_R9_Fp03_Value_Then_Call;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: V = 7
