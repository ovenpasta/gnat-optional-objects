--  Two use-visible subprograms with the same profile apart from null: a call
--  that both accept is ambiguous (see opt_name_applicable)

--  TEST: error -gnatX0
--  EXPECT: opt_name_applicable_reject.adb:32:09: error: ambiguous call, possible interpretations:
--  EXPECT: opt_name_applicable_reject.adb:33:09: error: ambiguous expression (cannot resolve "S")
--  EXPECT: opt_name_applicable_reject.adb:34:09: error: ambiguous call, possible interpretations:
--  EXPECT: opt_name_applicable_reject.adb:35:04: error: ambiguous call, possible interpretations:
--  ERRORS: 12

procedure Opt_Name_Applicable_Reject is
   type K is range 0 .. 99;

   package P is
      function M (A : K; B : K := 3) return K is (B);
      function S (A, B : K) return K is (A);
      procedure Q (X : K; Y : Integer) is null;
   end P;

   package Z is
      function M (A : null or K; B : K) return K is (77);
      function S (B, A : null or K) return K is (A);
      procedure Q (X : null or K; Z : Integer) is null;
   end Z;

   use P, Z;

   A : K;
   V : null or K := 5;
begin
   A := M (1);  --  OK
   A := M (1, 2);
   A := S (V, 2);
   A := S (A => 1, B => 2);
   Q (1, 1);
   Q (1, Z => 1);  --  OK
end Opt_Name_Applicable_Reject;
