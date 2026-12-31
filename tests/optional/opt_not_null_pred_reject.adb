--  Uses of "not null S" and "S range A .. B" that are rejected because of a
--  predicate of S, S being a subtype that includes null. The predicates of the
--  scalar subtype of S are not concerned.

procedure Opt_Not_Null_Pred_Reject is
   subtype Opt_Int is null or Integer;
   subtype Op is Opt_Int range 1 .. 10 with Dynamic_Predicate => Op /= 7;
   subtype Oq is Opt_Int range 1 .. 10 with Predicate => Oq /= 7;
   subtype Sub is Op;
   subtype Sub_5 is Sub range 1 .. 5;
   subtype Dir is null or Integer with Predicate => Dir /= 7;

   --  Each context of a null exclusion

   subtype N_Op is not null Op;
   subtype N_Sub is not null Sub range 1 .. 3;
   type A1 is array (1 .. 2) of not null Oq;
   type A2 is record
      C : not null Sub_5;
   end record;
   type A3 is new not null Dir;
   type A4 is new not null Op range 1 .. 3;
   A5 : not null Op := 1;
   procedure A6 (X : not null Op) is null;
   function A7 return not null Op is (1);

   --  In a generic unit, and in an instance

   generic
   package G is
      subtype T is Opt_Int with Predicate => T /= 7;
      subtype T2 is T range 1 .. 9;
      X : not null T2 := 1;
   end G;

   generic
   package H is
      subtype T is Opt_Int with Predicate => T /= 7;
      subtype T2 is T range 1 .. 9;
   end H;
   package I is new H;
   C1 : not null I.T := 1;
   C2 : not null I.T2 := 1;

   --  The predicate is given by a pragma, before or after "not null S"

   subtype P1 is Opt_Int;
   pragma Predicate (P1, P1 /= 7);
   D1 : not null P1 := 1;
   subtype P2 is Opt_Int;
   D2 : not null P2 := 1;
   pragma Predicate (P2, P2 /= 7);
   subtype P3 is Opt_Int;
   subtype P4 is P3;
   subtype D3 is not null P4;
   pragma Predicate (P3, P3 /= 7);
   subtype P5 is Opt_Int;
   subtype D4 is P5 range 1 .. 9;
   pragma Predicate (P5, P5 /= 7);

   --  Static matching: the predicates must come from the same declaration

   type E1 is array (1 .. 2) of Op range 1 .. 5;
   type E2 is array (1 .. 2) of Oq range 1 .. 5;
   type E3 is array (1 .. 2) of Opt_Int range 1 .. 5;
   type E4 is array (1 .. 2) of Sub range 1 .. 5;
   V1 : E1;
   V2 : E2 := E2 (V1);
   V3 : E3 := E3 (V1);
   V4 : E4 := E4 (V1);

   --  Legal

   subtype Even is Integer with Predicate => Even mod 2 = 0;
   subtype Opt_Even is null or Even;
   F1 : not null Opt_Even := 2;
   subtype F2 is not null Opt_Even range 1 .. 9;
   subtype P6 is Opt_Int;
   pragma Predicate (P6, P6 /= 7);
   F3 : P6 range 1 .. 9 := 1;
begin
   null;
end Opt_Not_Null_Pred_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_not_null_pred_reject.adb:15:29: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:16:30: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:17:42: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:19:20: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:21:28: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:22:28: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:23:18: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:24:31: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:25:32: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:33:20: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:42:19: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:43:19: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:49:18: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject.adb:52:04: error: predicate of "P2" is not yet supported after use of the optional subtype with "not null" or a constraint
--  EXPECT: opt_not_null_pred_reject.adb:56:04: error: predicate of "P3" is not yet supported after use of the optional subtype with "not null" or a constraint
--  EXPECT: opt_not_null_pred_reject.adb:59:04: error: predicate of "P5" is not yet supported after use of the optional subtype with "not null" or a constraint
--  EXPECT: opt_not_null_pred_reject.adb:68:19: error: component subtypes must statically match
--  EXPECT: opt_not_null_pred_reject.adb:69:19: error: component subtypes must statically match
--  ERRORS: 18
