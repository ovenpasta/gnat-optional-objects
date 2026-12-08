--  Interference check (pins), review6/s/d1 (item 11) and review7 A6: the
--  support of an optional type (the release procedure of a detached block,
--  the detach test of its Finalize, the pins of its Adjust and equality) is
--  always generated, whatever the state of the check where the type (its
--  wrapper) is declared; suppressing the check only removes the pins and
--  the explicit release checks from the code compiled with the check
--  suppressed. So code where the check is enabled protects the values of a
--  type declared with the check suppressed: the dereference is pinned and
--  the release in the callee raises Program_Error.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Suppress_Type is
   package Unchecked is
      pragma Suppress (Interference_Check);
      type Arr is array (1 .. 64) of Integer;
      type Rec is record
         A : Arr := (others => 1);
      end record;
      subtype Opt_Rec is null or Rec;
   end Unchecked;
   use Unchecked;

   Y : Opt_Rec;

   procedure Q (A : in out Arr) is
   begin
      Y := null;   --  explicit release in checked code: checked
      A (1) := 7;
   end Q;

begin
   Y := Rec'(others => <>);
   Q (Y.A);        --  checked code: the dereference is pinned
   Put_Line ("no exception");
exception
   when Program_Error => Put_Line ("PE ok: " & (if Y = null then "released"
                                                else "kept"));
end Opt_Pin_Suppress_Type;

--  TEST: compile -gnatX0 -gnatG
--  EXPECT: $system__optional_pins__check_release (
--  EXPECT: $system__optional_pins__pin (
--  EXPECT: recNID
--  EXPECT: $system__optional_pins__detach (

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: PE ok: kept

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: PE ok: kept
