--  Unchecked client of a checked type (see opt_pin_mixed_switches.adb)

pragma Suppress (Interference_Check);

with Opt_Mix_Checked; use Opt_Mix_Checked;

package Opt_Mix_User is
   procedure Copy_Twice;
   --  Copies H (the generated Adjust of the type of H is used, from a unit
   --  compiled with the check suppressed) and releases the copies
end Opt_Mix_User;
