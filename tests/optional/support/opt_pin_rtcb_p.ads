--  Support of opt_pin_runtime_callbacks.adb: callbacks for the run-time
--  library (library level, for the access-to-subprogram types of the
--  library) that release the optional object X when Kill is set.

with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings.Bounded;
package Opt_Pin_Rtcb_P is
   package B64 is new Ada.Strings.Bounded.Generic_Bounded_Length (64);

   type Arr is array (Positive range <>) of Integer;

   type Rec is record
      S  : String (1 .. 64) := (others => 'a');
      W  : Wide_String (1 .. 64) := (others => 'a');
      U  : Unbounded_String := To_Unbounded_String ((1 .. 64 => 'a'));
      BS : B64.Bounded_String := B64.To_Bounded_String ((1 .. 64 => 'a'));
      A  : Arr (1 .. 8) := (8, 7, 6, 5, 4, 3, 2, 1);
   end record;

   X    : null or Rec;
   Kill : Boolean := False;

   function Map (C : Character) return Character;
   function Wide_Map (C : Wide_Character) return Wide_Character;
   function Less (L, R : Integer) return Boolean;
end Opt_Pin_Rtcb_P;
