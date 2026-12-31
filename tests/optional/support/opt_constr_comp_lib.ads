--  See opt_constr_comp_unit.adb

package Opt_Constr_Comp_Lib is
   type Priv (D : Integer) is private;
   subtype O5 is null or Priv (5);
   function Make (D : Integer) return Priv;
   function Value (X : Priv) return Integer;

   type Node is private;
   function Link (X : Node; S : null or String) return Node;
   function Text (X : Node) return null or String;

   Def  : constant null or String (1 .. 2);
   Glob : null or String (1 .. 3) := "lib";
private
   type Priv (D : Integer) is record
      X : Integer;
      S : String (1 .. D);
   end record;

   type Node is record
      T    : null or String (1 .. 3);
      P    : O5;
      Next : null or Node;
   end record;

   Def : constant null or String (1 .. 2) := "ab";
end Opt_Constr_Comp_Lib;
