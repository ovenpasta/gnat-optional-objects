--  Support package of opt_scalar_check

package Opt_Scalar_Check_P is
   type Even is new Integer with Dynamic_Predicate => Even mod 2 = 0;
   type Color is (Red, Green, Blue);
   type Pos is range 1 .. 10;

   subtype Maybe is null or Integer;

   Lib_Null : null or Integer;
   Lib_Five : null or Integer := 5;
   Lib_Explicit : null or Integer := null;
   Lib_Pos : null or Pos := null;
   E : null or Even;

   type R is record
      C : null or Color;
      P : null or Pos;
   end record;

   Lib_R : R;

   procedure P (X : null or Integer);
   procedure Q (X : in out null or Color; Y : out null or Pos);
   function F (I : Integer) return null or Integer;
   procedure D (X : null or Integer := 3);
end Opt_Scalar_Check_P;
