--  "not null S range A .. B": no further error after an error on the subtype
--  mark. A constraint of an optional subtype that is not scalar is supported
--  in some contexts only.

procedure Opt_Not_Null_Reject_2 is
   subtype O is null or Integer;
   X : Integer;
   A : not null Undefd range 1 .. 5;
   B : not null X range 1 .. 5;
   C : not null Integer range 1 .. 5;
   D : not null O range 1 .. 5;
   subtype OS is null or String;
   E : OS (1 .. 5);
   subtype G is OS (1 .. 5);
   type R is record
      H : OS (1 .. 5);
   end record;
   type T is array (1 .. 2) of OS (1 .. 5);
   type Ac is access OS;
   Y : Ac := new OS (1 .. 5);
   function I return OS is
   begin
      return Z : OS (1 .. 5);
   end I;
   type Ad is access OS (1 .. 5);
   type De is new OS (1 .. 5);
   Z : O (1 .. 5);

   --  The predicate would be lost

   package P is
      subtype P1 is O;
      pragma Predicate (P1, P1 /= 7);
      procedure Pr (X : not null P1);
   end P;
   package body P is
      procedure Pr (X : not null P1) is null;
   end P;
begin
   null;
end Opt_Not_Null_Reject_2;

--  TEST: error -gnatX0
--  EXPECT: opt_not_null_reject_2.adb:8:17: error: "Undefd" is undefined
--  EXPECT: opt_not_null_reject_2.adb:9:17: error: subtype mark required in this context
--  EXPECT: opt_not_null_reject_2.adb:9:17: error: found "X" declared at line 7
--  EXPECT: opt_not_null_reject_2.adb:10:25: error: "not null" not allowed if constraint given
--  NOT-EXPECT: opt_not_null_reject_2.adb:13:
--  NOT-EXPECT: opt_not_null_reject_2.adb:14:
--  NOT-EXPECT: opt_not_null_reject_2.adb:16:
--  NOT-EXPECT: opt_not_null_reject_2.adb:18:
--  EXPECT: opt_not_null_reject_2.adb:20:18: error: constraint of an optional subtype is not yet supported in this context
--  EXPECT: opt_not_null_reject_2.adb:23:18: error: constraint of an optional subtype is not yet supported in this context
--  EXPECT: opt_not_null_reject_2.adb:25:22: error: constraint of an optional subtype is not yet supported in this context
--  EXPECT: opt_not_null_reject_2.adb:26:19: error: derivation from "OS" is not yet supported
--  EXPECT: opt_not_null_reject_2.adb:26:19: error: its objects would share the value of the optional object
--  EXPECT: opt_not_null_reject_2.adb:27:10: error: invalid constraint: type has no discriminant
--  EXPECT: opt_not_null_reject_2.adb:34:34: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_reject_2.adb:37:34: error: "not null" is not yet supported for an optional subtype with a predicate
--  ERRORS: 12
