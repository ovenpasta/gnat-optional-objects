--  Helper for opt_nat_lib.adb: the recursive structures of opt_nat_subp.adb
--  in a library package (spec and body)

package Opt_Nat_Trees is
   subtype Element is Integer;

   --  The tree of OPTIONAL_PLAN.md section 1

   type Tree is record
      Data        : Element;
      Left, Right : null or Tree;       --  recursion allowed; default null
   end record;

   procedure Insert (X : in out null or Tree; V : Element);
   --  Insert V in the binary search tree X

   function Count (X : null or Tree) return Natural;
   function Sum (X : null or Tree) return Integer;
   function Mirror (X : null or Tree) return null or Tree;
   function Leaf (V : Element) return null or Tree;

   --  A linked list

   type Node is record
      Value : Integer;
      Next  : null or Node;
   end record;

   procedure Append (L : in out null or Node; V : Integer);
   function Reverse_List (L : null or Node) return null or Node;
   function Image (L : null or Node) return String;

   --  An array of optional records, a record with several optional
   --  components

   type Forest is array (1 .. 3) of null or Tree;

   type Pair is record
      First, Second : null or Tree;
      Tag           : Natural := 0;
   end record;

   --  Mutual recursion

   type A;
   type B is record
      W  : Integer;
      As : null or A;
   end record;
   type A is record
      V  : Integer;
      Bs : null or B;
   end record;

   function Depth (X : null or A) return Natural;

   procedure Run;
   --  Run the checks of opt_nat_subp.adb on the types of this package

   --  For clients, which cannot write "null or" for the types of another
   --  unit yet (see OPTIONAL_PLAN.md 4.3, decision 1)

   subtype Opt_Tree is null or Tree;
   subtype Opt_Node is null or Node;

   Global : Opt_Tree;
   --  A library-level optional object, released at the end of the program
end Opt_Nat_Trees;
