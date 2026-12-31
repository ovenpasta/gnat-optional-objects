--  The inherited subprograms of an array type T with a parameter of subtype
--  "null or T (1 .. 3)": the constraint would not be checked for the derived
--  type. The other subprograms of T, and calls with values of T, are legal.

procedure Opt_Constr_Comp_Inherit_Reject is
   package P is
      type T is array (Positive range <>) of Integer;
      subtype O3 is null or T (1 .. 3);
      subtype S3 is null or String (1 .. 3);
      procedure Op (X : O3) is null;
      procedure Op_In_Out (X : in out O3) is null;
      function Op_Function (X : O3) return Integer is (1);
      procedure Op_Any (X : null or T) is null;
      procedure Op_String (X : T; S : S3) is null;
   end P;

   type D is new P.T;
   X : null or P.T := P.T'(1, 2, 3);
   Y : null or D := D'(1, 2, 3);
   I : Integer;
begin
   Op (Y);
   Op_In_Out (Y);
   I := Op_Function (Y);

   --  Legal

   P.Op (X);
   P.Op_In_Out (X);
   Op_Any (Y);
   Op_String (D'(1, 2), "abc");
end Opt_Constr_Comp_Inherit_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_constr_comp_inherit_reject.adb:22:08: error: actual for "X" of an inherited subprogram is not yet supported: the constraint of the parent type would not be checked
--  EXPECT: opt_constr_comp_inherit_reject.adb:23:15: error: actual for "X" of an inherited subprogram is not yet supported: the constraint of the parent type would not be checked
--  EXPECT: opt_constr_comp_inherit_reject.adb:24:22: error: actual for "X" of an inherited subprogram is not yet supported: the constraint of the parent type would not be checked
--  NOT-EXPECT: opt_constr_comp_inherit_reject.adb:28:
--  NOT-EXPECT: opt_constr_comp_inherit_reject.adb:29:
--  NOT-EXPECT: opt_constr_comp_inherit_reject.adb:30:
--  NOT-EXPECT: opt_constr_comp_inherit_reject.adb:31:
--  ERRORS: 3
