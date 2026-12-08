--  Interference check (pins), review6 item 2: calls to subprograms of the
--  run-time library that cannot execute user code (string and numeric
--  operations, Text_IO, Unbounded_String, Bounded_String instances without
--  formal subprograms, Character_Mapping (not a function), intrinsics)
--  take no pin, even with a by-reference actual that is a part of the
--  value of an optional object; with a mapping function, they do.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Fixed; use Ada.Strings.Fixed;
with Ada.Strings.Maps.Constants;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings.Bounded;
with Ada.Numerics.Elementary_Functions;
with Interfaces;
procedure Opt_Pin_Runtime_Safe is
   package B64 is new Ada.Strings.Bounded.Generic_Bounded_Length (64);
   use type B64.Bounded_String;

   type Rec is record
      S  : String (1 .. 8) := "abcdefgh";
      U  : Unbounded_String;
      BS : B64.Bounded_String;
      F  : Float := 2.0;
      M  : Interfaces.Unsigned_32 := 1;
   end record;

   X : null or Rec;
   N : Natural;
   F : Float;
   M : Interfaces.Unsigned_32;
   U : Unbounded_String;
begin
   X := (S => "abcdefgh", U => To_Unbounded_String ("xy"),
         BS => B64.To_Bounded_String ("pq"), F => 2.0, M => 1);
   Put_Line (X.S);
   N := Index (X.S, "d");
   N := N + Ada.Strings.Fixed.Count (X.S, "a");
   Translate (X.S, Ada.Strings.Maps.Constants.Upper_Case_Map);
   Append (X.U, "z");
   U := X.U & X.S;
   N := N + Length (X.U);
   B64.Append (X.BS, "r");
   N := N + B64.Length (X.BS);
   Put_Line (Head (X.S, 3) & To_String (X.U) & B64.To_String (X.BS));
   F := Ada.Numerics.Elementary_Functions.Sqrt (X.F);
   M := Interfaces.Shift_Left (X.M, 3);
   Put_Line (N'Image & F'Image & M'Image & Length (U)'Image);
   X := null;
end Opt_Pin_Runtime_Safe;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: abcdefgh
--  OUTPUT: ABCxyzpqr
--  OUTPUT:  11 1.41421E+00 8 11

--  TEST: compile -gnatX0 -gnatG
--  NOT-EXPECT: optional_pins__pin (
--  NOT-EXPECT: optional_pins__pin_group (
