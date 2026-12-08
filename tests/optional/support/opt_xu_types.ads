--  Helper for opt_xu_main.adb: types used with null or in other units.
--  This unit has no null inclusion of Rec, Arr or Mat; Node has one, so
--  its wrapper is declared here and reused by the other units.

package Opt_Xu_Types is
   type Rec is record
      N : Integer;
      S : String (1 .. 3);
   end record;

   type Arr is array (Positive range <>) of Integer;

   type Mat is array (1 .. 2, 1 .. 2) of Integer;

   type Node is record
      V    : Integer;
      Next : null or Node;
   end record;

   subtype Len_Range is Natural range 0 .. 20;
   type Var (Len : Len_Range := 0) is record
      Txt : String (1 .. Len);
   end record;
end Opt_Xu_Types;
