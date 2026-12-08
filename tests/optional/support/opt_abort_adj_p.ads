--  Support of opt_abort_adjust.adb: a controlled payload whose Adjust
--  contains abort completion points.

with Ada.Finalization;
package Opt_Abort_Adj_P is
   type C is new Ada.Finalization.Controlled with record
      N : Integer := 0;
   end record;
   overriding procedure Adjust (O : in out C);
   type Leaf is record V : String (1 .. 64) := (others => 'v'); L : null or Leaf; end record;
   Scratch, Src : null or Leaf;
   type Node is record
      P : C;
      S : String (1 .. 100) := (others => 'n');
   end record;
   OX, OY : null or Node;
   In_Adjust : Boolean := False;
   pragma Atomic (In_Adjust);
end Opt_Abort_Adj_P;
