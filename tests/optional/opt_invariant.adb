--  Null_Inclusion_Present / Null_Inclusion_In_Return_Present must never be
--  set on a node that has an access definition (or array type definition).
--  Every declaration below is diagnosed by the parser; -gnatq forces
--  semantic analysis anyway and -gnatdt dumps the tree, which must not
--  contain a set null inclusion flag (opt_object_class_reject.ads checks
--  that the same dump does show the flag when it is set).

procedure Opt_Invariant is
   type T is record
      A : Integer;
   end record;

   X1 : null or not null access T;
   X2 : null or access T;
   X3 : constant null or not null access T := null;
   procedure P1 (Q : null or not null access T) is null;
   procedure P2 (Q : null or access T) is null;
   function F1 return null or not null access T is (null);
   function F2 return null or access T is (null);
   type R is record
      C1 : null or not null access T;
      C2 : null or access T;
      C3 : aliased null or not null access T;
   end record;
   type A1 is array (1 .. 2) of null or not null access T;
   type A2 is array (1 .. 2) of null or access T;
   type AF1 is access function return null or not null access T;
   type AF2 is access function return null or access T;
   X4 : null or array (1 .. 2) of T;
begin
   null;
end Opt_Invariant;

--  TEST: error -gnatX0 -gnatq -gnatdt
--  EXPECT: opt_invariant.adb:13:09: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_invariant.adb:14:09: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_invariant.adb:15:18: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_invariant.adb:16:22: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_invariant.adb:17:22: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_invariant.adb:18:23: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_invariant.adb:19:23: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_invariant.adb:21:12: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_invariant.adb:22:12: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_invariant.adb:23:20: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_invariant.adb:25:33: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_invariant.adb:26:33: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_invariant.adb:27:39: error: "null or" and "not null" cannot both be given
--  EXPECT: opt_invariant.adb:28:39: error: "null or" not allowed for anonymous access type
--  EXPECT: opt_invariant.adb:29:09: error: "null or" not allowed for anonymous array type
--  EXPECT: N_Access_Definition
--  EXPECT: N_Access_Function_Definition
--  NOT-EXPECT: Null_Inclusion
--  NOT-EXPECT: not yet supported
--  ERRORS: 15
