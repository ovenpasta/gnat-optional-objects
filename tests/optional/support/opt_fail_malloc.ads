--  Fault injection for tests: the program is linked with -Wl,--wrap=malloc
--  (pragma Linker_Options below); the next call to malloc for exactly
--  Fail_Size bytes returns null.

with Interfaces.C;
with System;
package Opt_Fail_Malloc is
   pragma Linker_Options ("-Wl,--wrap=malloc");

   Fail_Size : Interfaces.C.size_t := 0;
   pragma Volatile (Fail_Size);
   Fail_Hits : Natural := 0;
   pragma Volatile (Fail_Hits);

   function Wrap_Malloc (N : Interfaces.C.size_t) return System.Address
     with Export, Convention => C, External_Name => "__wrap_malloc";
end Opt_Fail_Malloc;
