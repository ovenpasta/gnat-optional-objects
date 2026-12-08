--  Review 4, item 2: library units that copy the representation of values
--  of a formal type (review4/s/h01.adb: Sequential_IO and Storage_IO, use
--  after free and double free) are rejected when the actual type has an
--  optional part. Ada.Task_Attributes only when the type may fit in an
--  address (it is then stored directly in the task control block). The
--  lines marked OK are legal neighbours (see also opt_nat_lib_inst_ok.adb).

with Ada.Direct_IO;
with Ada.Sequential_IO;
with Ada.Storage_IO;
with Ada.Task_Attributes;
with Ada.Containers.Bounded_Holders;
with Ada.Containers.Vectors;
with GNAT.Dynamic_Tables;
with GNAT.Table;

procedure Opt_Nat_Lib_Inst is
   type Node is record
      D    : Integer := 0;
      Next : null or Node;
   end record;
   subtype Opt_Node is null or Node;
   type Only is record
      O : null or Node;
   end record;
   type Elem is record
      K : Integer := 0;
      O : null or Node;
   end record;
   type One is array (1 .. 1) of Opt_Node;
   type Two is array (1 .. 2) of Opt_Node;
   type Plain is record
      D : Integer := 0;
   end record;

   package S1 is new Ada.Sequential_IO (Node);                 --  ERROR
   package S2 is new Ada.Direct_IO (Element_Type => Elem);     --  ERROR
   package S3 is new Ada.Storage_IO (Opt_Node);                --  ERROR
   package S4 is new Ada.Task_Attributes (Opt_Node, null);     --  ERROR
   package S5 is new Ada.Task_Attributes (Only, (O => null));  --  ERROR
   package S6 is new Ada.Task_Attributes (One, (1 => null));   --  ERROR
   package S7 is new Ada.Containers.Bounded_Holders (Elem);    --  ERROR
   package S8 is new GNAT.Table (Node, Positive);              --  ERROR
   package S9 is new GNAT.Dynamic_Tables (Two, Natural);       --  ERROR
   package L1 is new Ada.Sequential_IO (Plain);                --  OK
   package L2 is new Ada.Task_Attributes (Elem, (0, null));    --  OK
   package L3 is new Ada.Task_Attributes (Two, (null, null));  --  OK
   package L4 is new Ada.Containers.Vectors (Positive, Elem);  --  OK
   package L5 is new GNAT.Table (Plain, Positive);             --  OK
begin
   null;
end Opt_Nat_Lib_Inst;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_lib_inst.adb:36:41: error: type "Node" with optional components cannot be the actual of an instance of "Sequential_IO"
--  EXPECT: opt_nat_lib_inst.adb:37:53: error: type "Elem" with optional components cannot be the actual of an instance of "Direct_IO"
--  EXPECT: opt_nat_lib_inst.adb:38:38: error: optional object type cannot be the actual of an instance of "Storage_IO"
--  EXPECT: opt_nat_lib_inst.adb:39:43: error: optional object type cannot be the actual of an instance of "Task_Attributes"
--  EXPECT: opt_nat_lib_inst.adb:40:43: error: type "Only" with optional components cannot be the actual of an instance of "Task_Attributes"
--  EXPECT: opt_nat_lib_inst.adb:41:43: error: type "One" with optional components cannot be the actual of an instance of "Task_Attributes"
--  EXPECT: opt_nat_lib_inst.adb:42:54: error: type "Elem" with optional components cannot be the actual of an instance of "Bounded_Holders"
--  EXPECT: opt_nat_lib_inst.adb:43:34: error: type "Node" with optional components cannot be the actual of an instance of "Table"
--  EXPECT: opt_nat_lib_inst.adb:44:43: error: type "Two" with optional components cannot be the actual of an instance of "Dynamic_Tables"
--  EXPECT: the instance would copy the internal pointer of the optional objects
--  NOT-EXPECT: opt_nat_lib_inst.adb:45:
--  NOT-EXPECT: opt_nat_lib_inst.adb:46:
--  NOT-EXPECT: opt_nat_lib_inst.adb:47:
--  NOT-EXPECT: opt_nat_lib_inst.adb:48:
--  NOT-EXPECT: opt_nat_lib_inst.adb:49:
--  NOT-EXPECT: _p
--  ERRORS: 18
