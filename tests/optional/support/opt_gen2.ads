--  Helper for opt_client.adb: a legal generic package

generic
   type Elem is private;
package Opt_Gen2 is
   type T is record
      E : Elem;
   end record;
end Opt_Gen2;
