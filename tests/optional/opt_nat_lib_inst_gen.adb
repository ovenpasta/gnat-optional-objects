--  Review 4, item 2: an instance of Ada.Sequential_IO in a generic unit is
--  rejected when the generic is instantiated with a type with optional
--  components.

with Ada.Sequential_IO;
procedure Opt_Nat_Lib_Inst_Gen is
   generic
      type T is private;
   package Wrap is
      package S is new Ada.Sequential_IO (T);
   end Wrap;
   type Node is record
      D    : Integer := 0;
      Next : null or Node;
   end record;
   package W is new Wrap (Node);
begin
   null;
end Opt_Nat_Lib_Inst_Gen;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_lib_inst_gen.adb:16:04: error: instantiation error at line 10
--  EXPECT: opt_nat_lib_inst_gen.adb:16:04: error: type "T" with optional components cannot be the actual of an instance of "Sequential_IO"
--  ERRORS: 3
