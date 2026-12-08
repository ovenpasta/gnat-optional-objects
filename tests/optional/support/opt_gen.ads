--  Helper for opt_client.adb: a generic package using null inclusion

generic
   type Elem is private;
package Opt_Gen is
   type T is record
      E : Elem;
   end record;

   X : null or T;
   procedure P (Y : null or T);
   function F return null or T;
end Opt_Gen;
