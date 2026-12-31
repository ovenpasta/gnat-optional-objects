--  Positions where NULL OR is not accepted in phase 1. By default each line
--  has exactly one error; with -gnatf some lines also show the message
--  that the parser gives for the construct after NULL OR (e.g. "anonymous
--  access type definition not allowed here").

procedure Opt_Out_Of_Scope is
   type T is record
      A : Integer;
   end record;
   type Acc is access T;

   type I is null or range 1 .. 10;
   type R1 is null or record B : Integer; end record;
   type A1 is access null or T;
   type A2 is access all null or T;
   type D1 is new null or T;
   X1 : null or access T;
   X2 : constant null or access T := null;
   type R2 (D : null or Acc) is null record;
   Y  : T;
   X3 : null or T renames Y;
   P  : Acc := new null or T;
   generic
      F : in null or T;
   package G1 is
   end G1;
   type R3 is record
      C : null or access T;
   end record;
   function F2 return T is
   begin
      return R : null or T do
         R.A := 1;
      end return;
   end F2;
   function F3 (X : null or access T) return Integer is (1);
   function F4 return null or access T is (null);
   type Arr is array (Positive range <>) of T;
   X4 : Arr := (1 .. 2 => (A => 1));
begin
   for E : null or T of X4 loop
      null;
   end loop;
end Opt_Out_Of_Scope;

--  TEST: error -gnatX0
--  NOT-EXPECT: opt_out_of_scope.adb:12:
--  EXPECT: opt_out_of_scope.adb:13:15: error: "null or" is not yet supported before a type definition that is not scalar
--  EXPECT: opt_out_of_scope.adb:14:22: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:15:26: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:16:19: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:17:09: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_out_of_scope.adb:18:18: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_out_of_scope.adb:19:17: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:21:17: error: "null or" not allowed in object renaming
--  EXPECT: opt_out_of_scope.adb:22:20: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:24:14: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:28:11: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_out_of_scope.adb:32:18: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:36:21: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_out_of_scope.adb:37:23: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_out_of_scope.adb:41:12: error: "null or" not allowed here
--  ERRORS: 15

--  Without -gnatX0, positions that never accept NULL OR say so directly;
--  type definitions accept it as an extension
--  TEST: error
--  EXPECT: opt_out_of_scope.adb:12:14: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_out_of_scope.adb:13:15: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_out_of_scope.adb:14:22: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:15:26: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:16:19: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:19:17: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:22:20: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:24:14: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:32:18: error: "null or" not allowed here
--  EXPECT: opt_out_of_scope.adb:41:12: error: "null or" not allowed here
--  ERRORS: 24
