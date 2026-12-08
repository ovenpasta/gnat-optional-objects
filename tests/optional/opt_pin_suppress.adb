--  Interference check (pins): pragma Suppress (Interference_Check) applies
--  to its scope, like the other checks: no pin and no release check is
--  generated there (interference is then erroneous), and the code of the
--  other scopes is checked. Units compiled with and without the check are
--  linked together (the body of support/opt_pin_unchecked.ad[sb] is
--  compiled with the check suppressed; the representation of optional
--  objects is the same). The type is declared with the check enabled (see
--  opt_pin_suppress_type.adb for a type declared with it suppressed).

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Pin_Unchecked; use Opt_Pin_Unchecked;

procedure Opt_Pin_Suppress is
   procedure Nuke is
   begin
      X := null;
   end Nuke;

   procedure Visit (A : in out Tree) is
   begin
      Nuke;
   end Visit;

   procedure Unchecked_Visit (A : in out Tree) is
   begin
      null;
   end Unchecked_Visit;

   procedure Unchecked is
      pragma Suppress (Interference_Check);
   begin
      Unchecked_Visit (X.Left);
   end Unchecked;

begin
   for D in 1 .. 5 loop
      Insert (X, (D * 3) mod 7 + 1);
   end loop;

   Unchecked;
   Put_Line ("sum" & Sum (X)'Image);

   begin
      Visit (X.Left);
      Put_Line ("no exception");
   exception
      when Program_Error =>
         Put_Line ("Program_Error, sum" & Sum (X)'Image);
   end;

   X := null;
end Opt_Pin_Suppress;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_unchecked.ads support/opt_pin_unchecked.adb
--  VALGRIND
--  OUTPUT: sum 22
--  OUTPUT: Program_Error, sum 22

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_unchecked.ads support/opt_pin_unchecked.adb
--  VALGRIND
--  OUTPUT: sum 22
--  OUTPUT: Program_Error, sum 22

--  The suppressed scope has no pin, the other ones have
--  TEST: compile -gnatX0 -gnatG
--  WITH: support/opt_pin_unchecked.ads support/opt_pin_unchecked.adb
--  EXPECT: opt_pin_suppress__unchecked_visit (opt_pin_unchecked__x._p.all.
--  EXPECT: $system__optional_pins__pin (

--  With -gnatp, no pin, no release check and no release procedure at all
--  TEST: compile -gnatX0 -gnatG -gnatp
--  WITH: support/opt_pin_unchecked.ads support/opt_pin_unchecked.adb
--  NOT-EXPECT: optional_pins
--  NOT-EXPECT: NID

