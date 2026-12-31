--  "not null S" for subtypes with predicates declared in another unit

with Opt_Constr_Pred_P; use Opt_Constr_Pred_P;

procedure Opt_Not_Null_Pred_Reject_2 is
   package I is new Gen (3);
   A : not null Op := 1;
   B : not null I.Loc range 1 .. 2 := 1;
   C : not null I.Loc_5 := 1;
   D : not null Opt_Int := 1;
begin
   null;
end Opt_Not_Null_Pred_Reject_2;

--  TEST: error -gnatX0
--  WITH: support/opt_constr_pred_p.ads
--  EXPECT: opt_not_null_pred_reject_2.adb:7:17: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject_2.adb:8:18: error: "not null" is not yet supported for an optional subtype with a predicate
--  EXPECT: opt_not_null_pred_reject_2.adb:9:18: error: "not null" is not yet supported for an optional subtype with a predicate
--  ERRORS: 3
