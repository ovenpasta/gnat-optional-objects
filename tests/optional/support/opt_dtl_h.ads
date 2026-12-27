--  For opt_derive_tagged_link.adb: private types that are not tagged, whose
--  full view is tagged, controlled or contains a controlled component

with Ada.Finalization;
package Opt_Dtl_H is
   type Tag is private;
   type Ctl is private;
   type Has is private;
   type Ifc is private;
   type Ext is private;

   Adjusted, Finalized : Natural := 0;

private
   type Itf is interface;
   type Tag is tagged record C : Integer := 7; end record;
   type Ctl is new Ada.Finalization.Controlled with record
      C : Integer := 7;
   end record;
   overriding procedure Adjust (X : in out Ctl);
   overriding procedure Finalize (X : in out Ctl);
   type Has is record C : Ctl; end record;
   type Ifc is new Itf with record C : Integer := 7; end record;
   type Ext is new Tag with record D : Integer := 8; end record;
end Opt_Dtl_H;
