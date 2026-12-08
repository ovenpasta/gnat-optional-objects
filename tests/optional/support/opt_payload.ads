--  Helper for the run tests of optional objects: a controlled payload that
--  counts its live objects (strict finalization)

with Ada.Finalization;

package Opt_Payload is
   Live : Integer := 0;
   --  Number of live Counted objects

   type Counted is new Ada.Finalization.Controlled with record
      Id : Integer := 0;
   end record;
   overriding procedure Initialize (C : in out Counted);
   overriding procedure Adjust     (C : in out Counted);
   overriding procedure Finalize   (C : in out Counted);
end Opt_Payload;
