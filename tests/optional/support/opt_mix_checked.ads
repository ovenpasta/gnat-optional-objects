--  Optional type declared in a unit compiled with the interference check
--  enabled, used by a unit compiled with it suppressed (see
--  opt_pin_mixed_switches.adb)

package Opt_Mix_Checked is
   type Cell is record
      S : String (1 .. 32) := (others => 'c');
   end record;

   H : null or Cell;

   type Pair is record
      A, B : null or Cell;
   end record;

   procedure Kill_H;
   --  Release H (checked: raises Program_Error if a block of H is pinned)
end Opt_Mix_Checked;
