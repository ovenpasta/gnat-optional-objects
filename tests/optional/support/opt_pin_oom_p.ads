--  Support of opt_pin_oom.adb: payloads whose copy runs a user-defined
--  Adjust, so that the generated Adjust of their optional wrapper pins the
--  source and the blocks it owns: 60 blocks of an array of records with
--  optional components (pinned on the group stack, and more than the
--  static entries of the pin table).

with Ada.Finalization;
package Opt_Pin_Oom_P is
   type C is new Ada.Finalization.Controlled with record
      N : Integer := 0;
   end record;
   overriding procedure Adjust (O : in out C);
   type Pay is record S : String (1 .. 32) := (others => 's'); end record;
   type Cell is record Sub : null or Pay; end record;
   type Cells is array (1 .. 60) of Cell;
   type Node is record
      P : C;
      K : Cells;
   end record;
   X, Y : null or Node;
end Opt_Pin_Oom_P;
