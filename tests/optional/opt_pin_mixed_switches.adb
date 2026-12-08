--  Interference check (pins), review7 A6 (and review6/s/d1): units compiled
--  with different states of the check link and run together. The type of
--  Opt_Mix_Types is declared with the check suppressed (configuration
--  pragma); its support is generated anyway (link: no undefined release
--  procedure), and this checked client pins the dereferences of its values:
--  the release done by unchecked code is detected when it is implicit
--  (detach in the generated Finalize, also generated) and explicit releases
--  done by checked code raise Program_Error. Conversely, the checked type of
--  Opt_Mix_Checked is used (copied) by an unchecked unit.

with Ada.Text_IO;     use Ada.Text_IO;
with Opt_Mix_Types;   use Opt_Mix_Types;
with Opt_Mix_Checked; use Opt_Mix_Checked;
with Opt_Mix_User;
procedure Opt_Pin_Mixed_Switches is
   procedure Release_Then_Write (S : in out String) is
   begin
      G := null;   --  explicit release in checked code: checked
      S (S'First) := 'z';
   end Release_Then_Write;

   procedure Implicit_Then_Write (S : in out String) is
   begin
      Clear_K;   --  implicit release of K.N in unchecked code (detach)
      S (S'First) := 'y';
   end Implicit_Then_Write;

begin
   G := (S => (others => 'g'), Next => null);
   begin
      Release_Then_Write (G.S);
      Put_Line ("1 no exception");
   exception
      when Program_Error => Put_Line ("1 PE ok, G kept: " & G.S (1 .. 2));
   end;

   K := (N => Node'(S => (others => 'k'), Next => null));
   begin
      Implicit_Then_Write (K.N.S);
      Put_Line ("2 no exception");
   exception
      when Program_Error =>
         Put_Line ("2 PE ok, K.N null: " & Boolean'Image (K.N = null));
   end;

   H := (S => (others => 'h'));
   Opt_Mix_User.Copy_Twice;
   Kill_H;
   Put_Line ("3 H null: " & Boolean'Image (H = null));
   Kill;
end Opt_Pin_Mixed_Switches;

--  TEST: run -gnatX0
--  WITH: support/opt_mix_types.ads support/opt_mix_types.adb
--  WITH: support/opt_mix_checked.ads support/opt_mix_checked.adb
--  WITH: support/opt_mix_user.ads support/opt_mix_user.adb
--  VALGRIND
--  OUTPUT: 1 PE ok, G kept: gg
--  OUTPUT: 2 PE ok, K.N null: TRUE
--  OUTPUT: 3 H null: TRUE

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_mix_types.ads support/opt_mix_types.adb
--  WITH: support/opt_mix_checked.ads support/opt_mix_checked.adb
--  WITH: support/opt_mix_user.ads support/opt_mix_user.adb
--  VALGRIND
--  OUTPUT: 1 PE ok, G kept: gg
--  OUTPUT: 2 PE ok, K.N null: TRUE
--  OUTPUT: 3 H null: TRUE

--  The support of the type is generated in the unit compiled with the
--  check suppressed (release procedure and detach test)

--  TEST: compile -gnatX0 -gnatG
--  WITH: support/opt_mix_types.ads support/opt_mix_types.adb
--  WITH: support/opt_mix_checked.ads support/opt_mix_checked.adb
--  WITH: support/opt_mix_user.ads support/opt_mix_user.adb
--  EXPECT: $system__optional_pins__pin (
