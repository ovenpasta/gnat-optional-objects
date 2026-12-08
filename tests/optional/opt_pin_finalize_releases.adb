--  Interference check (pins), review4/s/imp (W6): the user-defined Finalize
--  of the old value of a component of the target releases the optional
--  object that owns the target: Program_Error, raised by the Finalize (the
--  target's blocks are pinned during the assignment), turned into
--  Program_Error at the assignment (RM 7.6.1).

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Pin_Imp_P; use Opt_Pin_Imp_P; with Ada.Finalization;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Pin_Finalize_Releases is
   V : C;
begin
   X := Node'(P => (Ada.Finalization.Controlled with Kill => False, Pad => (others => 'a')),
              Left => Node'(P => (Ada.Finalization.Controlled with Kill => True, Pad => (others => 'b')), Left => null));
   begin
      X.Left.P := V;
      Put_Line ("done");
   exception
      when E : Program_Error => Put_Line ("Program_Error: " & Exception_Message (E));
   end;
   Put_Line ("X is " & (if X = null then "null" else "not null"));
   X := null;
end Opt_Pin_Finalize_Releases;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_imp_p.ads
--  WITH: support/opt_pin_imp_p.adb
--  VALGRIND
--  OUTPUT: Program_Error: adjust/finalize raised PROGRAM_ERROR: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: X is not null

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_imp_p.ads
--  WITH: support/opt_pin_imp_p.adb
--  VALGRIND
--  OUTPUT: Program_Error: adjust/finalize raised PROGRAM_ERROR: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: X is not null
