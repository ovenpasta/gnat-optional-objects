--  Step 2.4: "null or T" is a distinct type in this prototype (OPTIONAL_PLAN.md
--  4.3, decision 2), so subprograms may be overloaded on T and "null or T".
--  A T value is accepted where "null or T" is expected and the reverse, but
--  an interpretation that needs no such conversion is preferred (in both
--  directions); null selects the optional profile. (Under AI22-0152-1 the
--  two declarations would be homographs.)

procedure Opt_Nat_Ambig is
   type T is record
      A : Integer;
      N : null or T;
   end record;

   procedure Q (X : T) is null;
   procedure Q (X : null or T) is null;

   function F (X : T) return Integer is (1);
   function F (X : null or T) return Integer is (2);

   V : T := (A => 1, N => null);
   W : null or T;
   I : Integer;
begin
   Q (V);                                          --  OK, Q (X : T)
   Q (W);                                          --  OK, Q (X : null or T)
   Q (null);                                       --  OK
   I := F (V);                                     --  OK, F (X : T)
   I := F (null);                                  --  OK
   W := V;                                         --  OK
   V := W;                                         --  OK
end Opt_Nat_Ambig;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_ambig.adb:15:14: error: not fully conformant with declaration at line 14
--  EXPECT: opt_nat_ambig.adb:15:14: error: null inclusion for "X" does not match
--  EXPECT: opt_nat_ambig.adb:18:13: error: not fully conformant with declaration at line 17
--  EXPECT: opt_nat_ambig.adb:18:13: error: null inclusion for "X" does not match
--  NOT-EXPECT: opt_nat_ambig.adb:24:
--  NOT-EXPECT: opt_nat_ambig.adb:25:
--  NOT-EXPECT: opt_nat_ambig.adb:26:
--  NOT-EXPECT: opt_nat_ambig.adb:27:
--  NOT-EXPECT: opt_nat_ambig.adb:28:
--  NOT-EXPECT: opt_nat_ambig.adb:29:
--  NOT-EXPECT: opt_nat_ambig.adb:30:
--  NOT-EXPECT: _p
--  NOT-EXPECT: NI"
--  ERRORS: 4
