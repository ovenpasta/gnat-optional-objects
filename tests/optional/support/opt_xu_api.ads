--  Helper for opt_xu_main.adb: subprograms whose profiles have optional
--  objects of types of other units (unit A of the cross-unit tests)

with Opt_Xu_Inst;
with Opt_Xu_Types; use Opt_Xu_Types;

package Opt_Xu_Api is
   Global : null or Rec;
   Names  : array (1 .. 3) of null or String;

   function Image (X : null or Rec) return String;
   procedure Bump (X : in out null or Rec);
   procedure Fill (X : out null or Rec; N : Integer);
   function Name (I : Integer) return null or String;
   procedure Set (X : out null or String; S : String);
   function Same (X, Y : null or String) return Boolean;

   procedure Kill;
   --  Releases Global
   procedure Show (X : Rec);
   --  Calls Kill, then reads X

   procedure Swap (X, Y : in out null or Arr);
   function Take (X : in out null or Arr) return null or Arr;
   procedure Q (X : null or Opt_Xu_Inst.Pair; Y : out null or Opt_Xu_Inst.Pair);
   function Sum (M : null or Mat) return Integer;
   function Var_Len (V : null or Var) return Integer;
end Opt_Xu_Api;
