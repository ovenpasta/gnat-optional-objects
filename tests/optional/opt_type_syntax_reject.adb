--  "null or" before a type definition: a GNAT extension, only supported for
--  scalar type definitions, and illegal elsewhere in a type declaration.

procedure Opt_Type_Syntax_Reject is
   type E1 is null or (X, Y);
   type R1 is null or record F : Integer; end record;
   type R2 is null or null record;
   type A1 is null or array (1 .. 3) of Integer;
   type P1 is null or access Integer;
   type P2 is null or not null access Integer;
   type D1 is null or new Integer;
   package P is
      type V1 is null or private;
      type V2 is null or tagged private;
      type V3 is null or limited private;
   private
      type V1 is range 1 .. 2;
      type V2 is tagged null record;
      type V3 is range 1 .. 2;
   end P;
   type I1 is null or interface;
   type I2 is null or synchronized interface;
   type T1 is null or tagged record F : Integer; end record;
   type T2 is null or abstract tagged null record;
   type N1 is null or Integer;
begin
   null;
end Opt_Type_Syntax_Reject;

--  TEST: error -gnatX0
--  NOT-EXPECT: opt_type_syntax_reject.adb:5:
--  EXPECT: opt_type_syntax_reject.adb:6:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:7:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:8:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:9:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:10:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:11:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:13:18: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:14:18: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:15:18: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:21:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:22:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:23:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:24:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_type_syntax_reject.adb:25:22: error: missing "new"
--  ERRORS: 14
--  TEST: error -gnat2022
--  EXPECT: opt_type_syntax_reject.adb:5:15: error: null inclusion is a GNAT-specific extension
--  EXPECT: error: unit must be compiled with -gnatX0
--  TEST: error -gnatX
--  EXPECT: opt_type_syntax_reject.adb:5:15: error: null inclusion is a GNAT-specific extension
