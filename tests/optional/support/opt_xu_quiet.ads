--  Helper for opt_xu_main.adb: a unit compiled with the interference check
--  suppressed (mixed suppression across units)

pragma Suppress (Interference_Check);

with Opt_Xu_Types; use Opt_Xu_Types;

package Opt_Xu_Quiet is
   Store : null or Rec;
   procedure Put (X : null or Rec);
   function Get return null or Rec;
   procedure Twice (X : in out null or String);
   procedure Clear;
   --  Releases Store
end Opt_Xu_Quiet;
