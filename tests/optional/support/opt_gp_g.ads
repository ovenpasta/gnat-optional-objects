with Opt_Gp_Types; use Opt_Gp_Types;

generic
   Id : Integer;
package Opt_Gp_G is

   type Rec is record
      N : null or Integer;
      C : null or Color;
      S : null or String;
      P : null or Point;
   end record;

   Vn : null or Integer;
   Vc : null or Color := Blue;
   Vs : null or String;
   Vp : null or Point;
   Kn : constant null or Integer := 10 + Id;
   Ks : constant null or String := "const";

   procedure Put_N (X : null or Integer := null);
   procedure Put_C (X : null or Color := null);
   procedure Put_S (X : null or String := null);
   procedure Put_P (X : null or Point := null);

   function Get_N return null or Integer;
   function Get_C return null or Color;
   function Get_S return null or String;
   function Get_P return null or Point;

   procedure Copy_All (R : in out Rec);
   --  Exercise the variables, constants and private operations of the body

end Opt_Gp_G;
