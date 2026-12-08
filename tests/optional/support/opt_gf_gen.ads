--  Helper for opt_gen_formal.adb: a generic package with a recursive record
--  type of the template whose components are optional

generic
   type E is private;
package Opt_Gf_Gen is
   type Node is record
      V    : null or E;
      Next : null or Node;
   end record;

   function Len (N : null or Node) return Natural is
     (if N = null then 0 else 1 + Len (N.Next));

   function Rev (N : in out null or Node) return null or Node;
   --  Reverse the list N in place (by moves), leaving N null
end Opt_Gf_Gen;
