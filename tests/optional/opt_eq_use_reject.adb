--  Equalities that a use clause makes legal, with a meaning that they must
--  not have silently without it (see opt_eq_use.adb)

with Opt_Eq_Use_P;
procedure Opt_Eq_Use_Reject is
   package P renames Opt_Eq_Use_P;
   B : Boolean;
begin
   B := P.VT = P.F;
   B := P.F = P.VT;
   B := P.VR = P.G;
   B := P.K = P.K;
   B := P.K /= P.K;
   B := "=" (P.K, P.K);
   declare
      use Opt_Eq_Use_P;
   begin
      B := P.VT = P.F;
      B := P.F = P.VT;
      B := P.VR = P.G;
      B := P.K = P.K;
      B := P.K /= P.K;
      B := "=" (P.K, P.K);
   end;

   --  The operands are both of type T or null or T

   B := P.F = P.F;
   B := P.F /= P.F;
   B := "=" (P.F, P.F);
   B := P.G = P.G;
   B := P.G /= P.G;
   B := "/=" (P.G, P.G);
   declare
      generic
      package Gen is
         B1 : Boolean := P.F = P.F;
         B2 : Boolean := P.G /= P.G;
      end Gen;
      use type P.T;
      use type P.R;
   begin
      B := P.F = P.F;
      B := P.F /= P.F;
      B := "=" (P.F, P.F);
      B := P.G = P.G;
      B := P.G /= P.G;
      B := "/=" (P.G, P.G);
   end;
end Opt_Eq_Use_Reject;

--  TEST: error -gnatX0 -gnatws
--  WITH: support/opt_eq_use_p.ads
--  EXPECT: opt_eq_use_reject.adb:9:14: error: operator for type "T" defined at opt_eq_use_p.ads:4 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:9:14: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:10:13: error: operator for type "T" defined at opt_eq_use_p.ads:4 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:10:13: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:11:14: error: operator for type "R" defined at opt_eq_use_p.ads:5 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:11:14: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:12:13: error: operator for type "Other" defined at opt_eq_use_p.ads:8 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:12:13: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:13:13: error: operator for type "Other" defined at opt_eq_use_p.ads:8 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:13:13: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:14:09: error: incompatible arguments for operator
--  EXPECT: opt_eq_use_reject.adb:28:13: error: operator for type "T" defined at opt_eq_use_p.ads:4 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:28:13: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:29:13: error: operator for type "T" defined at opt_eq_use_p.ads:4 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:29:13: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:30:09: error: incompatible arguments for operator
--  EXPECT: opt_eq_use_reject.adb:31:13: error: operator for type "R" defined at opt_eq_use_p.ads:5 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:31:13: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:32:13: error: operator for type "R" defined at opt_eq_use_p.ads:5 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:32:13: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:33:09: error: incompatible arguments for operator
--  EXPECT: opt_eq_use_reject.adb:37:30: error: operator for type "T" defined at opt_eq_use_p.ads:4 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:37:30: error: use clause would make operation legal
--  EXPECT: opt_eq_use_reject.adb:38:30: error: operator for type "R" defined at opt_eq_use_p.ads:5 is not directly visible
--  EXPECT: opt_eq_use_reject.adb:38:30: error: use clause would make operation legal
--  ERRORS: 25
