--  An instance of Opt_Gp_G inside a generic

with Opt_Gp_Types; use Opt_Gp_Types;
with Opt_Gp_G;

generic
package Opt_Gp_Wrap is
   procedure Run
     (N : null or Integer; C : null or Color;
      S : null or String; P : null or Point);
   function Last_S return null or String;
end Opt_Gp_Wrap;
