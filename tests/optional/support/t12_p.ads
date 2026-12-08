with Ada.Finalization;
package T12_P is
   type C is new Ada.Finalization.Controlled with record
      Kill : Boolean := False;
   end record;
   overriding procedure Adjust (O : in out C);
   type Pay is record S : String (1 .. 32) := (others => 's'); end record;
   type Cell is record Sub : null or Pay; end record;
   type Cells is array (1 .. 80) of Cell;
   type Node is record
      P    : C;
      K    : Cells;
   end record;
   X, Y : null or Node;
   Mode : Character := 'a';
   pragma Atomic (Mode);
   task R is
      entry Interfere;
   end R;
end T12_P;
