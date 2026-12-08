--  Generic unit of opt_gm_main.adb: null or a formal type in a generic
--  package declared in its own unit

generic
   type E (<>) is private;
   with function Img (X : E) return String;
package Opt_Gm_Gen is
   subtype Opt_E is null or E;

   type Node is record
      V    : null or E;
      Next : null or Node;
   end record;

   function Push (L : null or Node; X : E) return Node;
   function Image (L : null or Node) return String;
   function First (L : Node) return null or E;
   procedure Set_First (L : in out Node; X : null or E);
   function Length (L : null or Node) return Natural;
end Opt_Gm_Gen;
