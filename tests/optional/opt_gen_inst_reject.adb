--  Null inclusions of formal types whose actual is not supported, reported
--  as instantiation errors (one per instance), next to legal instances

with Ada.Strings.Unbounded;

procedure Opt_Gen_Inst_Reject is
   generic
      type E (<>) is private;
   package GP is
      type Node is record
         V : null or E;
      end record;
      function Is_Null (N : Node) return Boolean is (N.V = null);
   end GP;

   type TT is tagged record
      I : Integer;
   end record;
   subtype S5 is String (1 .. 5);
   type R is record
      I : Integer;
   end record;
   subtype R2 is R;

   package I1 is new GP (Integer);
   package I2 is new GP (TT'Class);
   package I3 is new GP (S5);
   package I4 is new GP (R2);

   --  Legal

   package L1 is new GP (R);
   package L2 is new GP (String);
   package L3 is new GP (TT);
   package L4 is new GP (Ada.Strings.Unbounded.Unbounded_String);
begin
   null;
end Opt_Gen_Inst_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_gen_inst_reject.adb:25:04: error: instantiation error at line 11
--  EXPECT: opt_gen_inst_reject.adb:25:04: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_gen_inst_reject.adb:26:04: error: null inclusion is not yet supported for class-wide types
--  EXPECT: opt_gen_inst_reject.adb:27:04: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_gen_inst_reject.adb:28:04: error: null inclusion is not yet supported for a subtype other than a first subtype
--  NOT-EXPECT: opt_gen_inst_reject.adb:32:
--  NOT-EXPECT: opt_gen_inst_reject.adb:33:
--  NOT-EXPECT: opt_gen_inst_reject.adb:34:
--  NOT-EXPECT: opt_gen_inst_reject.adb:35:
--  ERRORS: 8
