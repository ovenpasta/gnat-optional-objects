--  Interference check (pins), review6/s/a04.adb: with front-end inlining
--  (-gnatN), a call is replaced by a renaming of its actuals followed by the
--  body; a call whose actual is a part of the value of an optional object
--  is not inlined (Inline_Always, Inline, an expression function, a
--  function returning an unconstrained type), so that the actual stays
--  pinned during the body: the release in the body raises Program_Error.
--  Back-end inlining (-gnatn) keeps the call and its pins.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Opt_Pin_Inline_P; use Opt_Pin_Inline_P;
procedure Opt_Pin_Inline is
   R : Integer;
begin
   for Case_Id in 1 .. 4 loop
      X := (F => 1, A => (others => 1), S => (others => 's'));
      begin
         case Case_Id is
            when 1 => Clobber (X);
            when 2 => Clobber2 (X);
            when 3 => R := Sum_After_Kill (X.A);
            when others => Put_Line (Upper_After_Kill (X.S));
         end case;
         Put_Line (Case_Id'Image & " no exception");
      exception
         when E : Program_Error =>
            Put_Line (Case_Id'Image & " " & Exception_Message (E));
      end;
   end loop;
   X := null;
end Opt_Pin_Inline;

--  TEST: run -gnatX0 -gnatN
--  WITH: support/opt_pin_inline_p.ads support/opt_pin_inline_p.adb
--  VALGRIND
--  OUTPUT:  1 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 System.Optional_Pins.Raise_In_Use: optional object is in use

--  TEST: run -gnatX0 -gnatN -O2
--  WITH: support/opt_pin_inline_p.ads support/opt_pin_inline_p.adb
--  VALGRIND
--  OUTPUT:  1 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 System.Optional_Pins.Raise_In_Use: optional object is in use

--  TEST: run -gnatX0 -gnatn -O2
--  WITH: support/opt_pin_inline_p.ads support/opt_pin_inline_p.adb
--  VALGRIND
--  OUTPUT:  1 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 System.Optional_Pins.Raise_In_Use: optional object is in use
