with Opt_Gp_Types; use Opt_Gp_Types;

generic
package Opt_Gp_G.Child is
   procedure Forward
     (N : null or Integer; C : null or Color;
      S : null or String; P : null or Point);
   function Both return Rec;
end Opt_Gp_G.Child;
