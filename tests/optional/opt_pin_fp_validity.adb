--  Review7 FP5: with validity checks (-gnatVa), an assignment of a qualified
--  aggregate whose components read the target (Depth from Env, Outer =>
--  Env) and that has a controlled component no longer gets Program_Error:
--  its source is built in a region of its own (see opt_pin_fp_qual_agg.adb).

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Opt_Pin_Fp_Validity is
   type Ctl is new Ada.Finalization.Controlled with null record;
   type Scope is record
      Depth : Natural;
      C     : Ctl;
      Outer : null or Scope;
   end record;
   Env : null or Scope;
   procedure Open_Scope is
   begin
      Env := Scope'(Depth => (if Env = null then 0 else Env.Depth + 1),
                    C => (Ada.Finalization.Controlled with null record),
                    Outer => Env);
   end Open_Scope;
begin
   Open_Scope;
   Open_Scope;
   Put_Line ("depth" & Env.Depth'Image);
   Env := null;
end Opt_Pin_Fp_Validity;

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: depth 1

--  TEST: run -gnatX0 -gnatVa -O2
--  VALGRIND
--  OUTPUT: depth 1

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: depth 1
