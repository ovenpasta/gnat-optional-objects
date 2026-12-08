--  Helper for the run tests of optional objects: a controlled payload that
--  counts its live objects and its copies (strict finalization)

with Ada.Finalization;

package Opt_Count is
   Live   : Integer := 0;  --  Number of live Item objects
   Copies : Natural := 0;  --  Number of calls to Adjust (copies)
   Finals : Natural := 0;  --  Number of calls to Finalize

   Fail_Copy : Boolean := False;
   --  When set, Adjust raises Program_Error

   type Item is new Ada.Finalization.Controlled with record
      Id : Integer := 0;
   end record;
   overriding procedure Initialize (C : in out Item);
   overriding procedure Adjust     (C : in out Item);
   overriding procedure Finalize   (C : in out Item);

   procedure Reset;
   --  Set Copies and Finals to 0
end Opt_Count;
