--  Steps 2.2 to 2.4: operations that are not defined for optional objects
--  (or not supported yet) are rejected cleanly, with messages that show the
--  optional type as null or T

procedure Opt_Nat_Reject is
   type T is record
      A : Integer;
   end record;

   subtype O is null or T;

   X : O;
   Y : null or T;
   V : T := (A => 1);
   B : Boolean;
   I : Integer;
begin
   V := T (X);                                --  OK since step 3.4
   X := O (V);                                --  ERROR
   B := X < Y;                                --  ERROR
   B := X = V;                                --  OK since step 3.4
   Y := Y & Y;                                --  ERROR
   I := Y;                                    --  ERROR
   Y := 5;                                    --  ERROR
   I := (case Y is when null => 1, when others => 2);  --  ERROR

   case Y is                                  --  ERROR
      when null => null;
      when others => null;
   end case;
end Opt_Nat_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_reject.adb:19:09: error: invalid conversion, not compatible with type "T" defined at line 6
--  EXPECT: opt_nat_reject.adb:20:11: error: there is no applicable operator "<" for type "T" defined at line 6
--  EXPECT: opt_nat_reject.adb:22:11: error: there is no applicable operator "&" for type "T" defined at line 6
--  EXPECT: opt_nat_reject.adb:23:09: error: expected type "Standard.Integer"
--  EXPECT: opt_nat_reject.adb:23:09: error: found type null or "T" defined at line 6
--  EXPECT: opt_nat_reject.adb:24:09: error: expected type null or "T" defined at line 6
--  EXPECT: opt_nat_reject.adb:24:09: error: found type universal integer
--  EXPECT: opt_nat_reject.adb:25:15: error: expected a discrete type
--  EXPECT: opt_nat_reject.adb:25:15: error: found type null or "T" defined at line 6
--  EXPECT: opt_nat_reject.adb:27:09: error: case on an optional object is not yet supported
--  NOT-EXPECT: _p
--  NOT-EXPECT: NI"
--  NOT-EXPECT: abandoned
--  ERRORS: 10
