--  Completions of deferred constants whose subtype does not match (RM 7.4(6))

procedure Opt_Constr_Deferred_Reject is
   subtype Small is Integer range 1 .. 100;
   type Real is digits 6;
   subtype Opt_Small is null or Small;
   subtype Opt_Real is null or Real;
   subtype Pred is Opt_Small with Dynamic_Predicate => Pred /= 7;

   package P is
      A1 : constant not null Opt_Small range 10 .. 20;
      A2 : constant not null Opt_Small;
      A3 : constant Opt_Small range 10 .. 20;
      A4 : constant Opt_Small;
      A5 : constant not null Opt_Small range 10 .. 20;
      A6 : constant Opt_Small range 10 .. 20;
      A7 : constant Opt_Real range 1.0 .. 2.0;
      A8 : constant Pred range 10 .. 20;
      B1 : constant not null Opt_Small range 10 .. 20;
   private
      A1 : constant not null Opt_Small range 10 .. 21 := 15;
      A2 : constant not null Opt_Small range 10 .. 20 := 15;
      A3 : constant Opt_Small range 10 .. 21 := 15;
      A4 : constant Opt_Small range 10 .. 20 := 15;
      A5 : constant Opt_Small range 10 .. 20 := 15;
      A6 : constant not null Opt_Small range 10 .. 20 := 15;
      A7 : constant Opt_Real := 1.5;
      A8 : constant Opt_Small range 10 .. 20 := 15;
      B1 : constant not null Opt_Small := 15;
   end P;
begin
   null;
end Opt_Constr_Deferred_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_constr_deferred_reject.adb:21:07: error: subtype does not statically match deferred declaration at line 11
--  EXPECT: opt_constr_deferred_reject.adb:22:07: error: subtype does not statically match deferred declaration at line 12
--  EXPECT: opt_constr_deferred_reject.adb:23:07: error: subtype does not statically match deferred declaration at line 13
--  EXPECT: opt_constr_deferred_reject.adb:24:07: error: subtype does not statically match deferred declaration at line 14
--  EXPECT: opt_constr_deferred_reject.adb:25:07: error: type does not match declaration at line 15
--  EXPECT: opt_constr_deferred_reject.adb:26:07: error: type does not match declaration at line 16
--  EXPECT: opt_constr_deferred_reject.adb:27:07: error: subtype does not statically match deferred declaration at line 17
--  EXPECT: opt_constr_deferred_reject.adb:28:07: error: subtype does not statically match deferred declaration at line 18
--  EXPECT: opt_constr_deferred_reject.adb:29:07: error: subtype does not statically match deferred declaration at line 19
--  ERRORS: 9
