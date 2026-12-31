with Opt_Type_Attr_P; use Opt_Type_Attr_P;
generic
   type F is private;
   Low : Integer;
package Opt_Type_Attr_G is
   type U is null or range 1 .. 50;
   type C is null or (Red, Green, Blue);
   subtype US is U range 3 .. 9;
   subtype O is null or Plain;
   subtype D is U range U'Val (Low) .. U'Last;
   K1 : constant := I'Pos (I'Last);
   K2 : constant Integer := U'Pos (US'Last) + C'Pos (C'Last);
   K3 : constant Integer := D'Pos (D'First) + D'Range_Length;
   B1 : constant Boolean := U'Base'First < 0 and then I'Base'Last >= 100;
   function Next (X : U) return U is (U'Succ (X));
   function Next (X : I) return I is (I'Succ (X))
     with Pre => I'Pos (X) > 0;
   function Same (X : F) return F is (X);
   procedure Show (X : U; Y : C := C'Last; Z : I := I'Value ("null");
                   S : String := "null");
end Opt_Type_Attr_G;
