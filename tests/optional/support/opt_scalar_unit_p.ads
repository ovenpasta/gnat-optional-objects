--  Support package of opt_scalar_unit: scalar optionals in a spec

package Opt_Scalar_Unit_P is
   type Color is (Red, Green, Blue);

   subtype Maybe is null or Integer;

   Total : null or Integer;
   Flag  : null or Boolean := True;
   Hue   : null or Color := null;

   type Pair is record
      L, R : null or Integer;
   end record;

   type Pairs is array (1 .. 2) of Pair;

   procedure P (X : null or Integer);
   procedure Fill (X : out null or Color; Y : in out null or Integer);
   function F (I : Integer) return null or Integer;
   procedure D (X : null or Integer := 3);
end Opt_Scalar_Unit_P;
