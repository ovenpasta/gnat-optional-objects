--  Optional type declared in a unit compiled with the interference check
--  suppressed (configuration pragma of this file, as if compiled with
--  -gnatp): its support (release procedure, detach test, pins of Adjust and
--  equality) is generated anyway, so checked clients link and are protected
--  (see opt_pin_mixed_switches.adb).

pragma Suppress (Interference_Check);

package Opt_Mix_Types is
   type Node is record
      S    : String (1 .. 32) := (others => 'a');
      Next : null or Node;
   end record;

   G : null or Node;

   type Holder is record
      N : null or Node;
   end record;
   K : Holder;

   procedure Kill;
   --  Release G (explicitly, in code compiled with the check suppressed:
   --  no release check here)

   procedure Clear_K;
   --  K := (N => null), in code compiled with the check suppressed: the
   --  block of K.N is released implicitly (by the generated Finalize of the
   --  wrapper, which detaches a pinned block whatever the state of the
   --  check)

   procedure Use_In_Unchecked (S : in out String);
   --  Release G, then write S (erroneous if S is a part of G, in this unit)
end Opt_Mix_Types;
