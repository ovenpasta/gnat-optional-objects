--  Subprograms of two packages with the same profile apart from null do not
--  hide each other: their names are ambiguous if both are use-visible (8.4)

--  TEST: error -gnatX0
--  EXPECT: opt_name_hiding_reject.adb:37:
--  EXPECT: opt_name_hiding_reject.adb:38:
--  EXPECT: opt_name_hiding_reject.adb:39:
--  EXPECT: opt_name_hiding_reject.adb:41:
--  EXPECT: opt_name_hiding_reject.adb:43:
--  EXPECT: opt_name_hiding_reject.adb:46:
--  EXPECT: subprogram "F" overrides inherited operation
--  ERRORS: 21

procedure Opt_Name_Hiding_Reject is
   package P is
      type K is range 0 .. 99;
      type E is (Red, Green);
      function F (L : K) return K is (70);
   end P;

   package Q is
      function F (L : null or P.K) return null or P.K is (71);
      function Red return null or P.E is (P.Green);
   end Q;

   use P, Q;

   generic
      with function F (L : K) return K is <>;
   package Gn is
   end Gn;

   package Inner is
      type D is new P.K;
      not overriding function F (L : null or D) return null or D is (1);
   end Inner;
   V1 : K := F (1);
   V2 : null or K := F (1);
   V3 : E := Red;

   function R1 (L : K) return K renames F;

   package I1 is new Gn;

   procedure Call (X : K) is
      Y : K := F (X);
   begin
      null;
   end Call;
begin
   null;
end Opt_Name_Hiding_Reject;
