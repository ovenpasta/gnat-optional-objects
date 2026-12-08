--  Step 2.4: an aggregate whose expected type is "null or T" is an aggregate
--  of T (nested ones too): errors are reported in terms of T, and an
--  aggregate of the hidden wrapper type cannot be written (its component
--  name _p is not an identifier). Also: a T value is not a variable of type
--  "null or T", so it cannot be the actual of an in out or out parameter.

procedure Opt_Nat_Aggr is
   type T is record
      A    : Integer;
      Next : null or T;
   end record;

   subtype O is null or T;

   procedure Upd (X : in out null or T) is null;
   procedure Set (X : out null or T) is null;

   X : null or T := (A => 1, Next => null);           --  OK
   Y : O := O'(A => 2, others => <>);                  --  OK
   V : T := (A => 3, Next => (A => 4, Next => null));  --  OK
begin
   X := (others => null);                              --  ERROR: A
   X := (A => 1);                                      --  ERROR: Next
   X := (A => 1, Next => (A => 2, Nxt => null));       --  ERROR: Nxt
   X := (null record);                                 --  ERROR
   X := O'(5);                                         --  ERROR
   Y := (1, null);                                     --  OK
   Y := (X with delta A => 7);                         --  OK
   Upd (V);                                            --  ERROR
   Set (V);                                            --  ERROR
   Upd (X);                                            --  OK
end Opt_Nat_Aggr;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_aggr.adb:22:10: error: components in "others" choice must have same type
--  EXPECT: opt_nat_aggr.adb:22:20: error: expected type "Standard.Integer"
--  EXPECT: opt_nat_aggr.adb:22:20: error: found type universal access
--  EXPECT: opt_nat_aggr.adb:23:09: error: no value supplied for component "Next"
--  EXPECT: opt_nat_aggr.adb:24:26: error: no value supplied for component "Next"
--  EXPECT: opt_nat_aggr.adb:24:35: error: "Nxt" is not a component of type "T" defined at line 8
--  EXPECT: opt_nat_aggr.adb:24:35: error: possible misspelling of "Next"
--  EXPECT: opt_nat_aggr.adb:25:09: error: record aggregate cannot be null
--  EXPECT: opt_nat_aggr.adb:26:12: error: expected type "O" defined at line 13
--  EXPECT: opt_nat_aggr.adb:26:12: error: found type universal integer
--  EXPECT: opt_nat_aggr.adb:29:09: error: expected type null or "T" defined at line 8
--  EXPECT: opt_nat_aggr.adb:29:09: error: found type "T" defined at line 8
--  EXPECT: opt_nat_aggr.adb:30:09: error: expected type null or "T" defined at line 8
--  EXPECT: opt_nat_aggr.adb:30:09: error: found type "T" defined at line 8
--  NOT-EXPECT: opt_nat_aggr.adb:18:
--  NOT-EXPECT: opt_nat_aggr.adb:19:
--  NOT-EXPECT: opt_nat_aggr.adb:20:
--  NOT-EXPECT: opt_nat_aggr.adb:27:
--  NOT-EXPECT: opt_nat_aggr.adb:28:
--  NOT-EXPECT: opt_nat_aggr.adb:31:
--  NOT-EXPECT: _p
--  NOT-EXPECT: NI"
--  NOT-EXPECT: abandoned
--  ERRORS: 14
