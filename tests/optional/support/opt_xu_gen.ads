--  Helper for opt_xu_main.adb: a generic package declaring a record type
generic
   type Elem is private;
package Opt_Xu_Gen is
   type Pair is record
      A, B : Elem;
   end record;
end Opt_Xu_Gen;
