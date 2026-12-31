--  Attributes that the compiler resolves during their analysis, of a type
--  that is not that of the expected optional object. (WT: wrong type)

--  TEST: error -gnatX0
--  ERRORS: 14
--  EXPECT: opt_attr_resolved_reject.adb:23:35: error: expected type null or
--  EXPECT: opt_attr_resolved_reject.adb:24:29: error: expected type null or
--  EXPECT: opt_attr_resolved_reject.adb:25:30: error: expected type null or
--  EXPECT: opt_attr_resolved_reject.adb:26:28: error: expected type null or
--  EXPECT: opt_attr_resolved_reject.adb:27:37: error: expected type null or
--  EXPECT: opt_attr_resolved_reject.adb:30:10: error: expected type null or
--  EXPECT: opt_attr_resolved_reject.adb:31:10: error: expected type null or

procedure Opt_Attr_Resolved_Reject is
   type R is record
      A : Integer;
   end record;
   type NS is new String;
   type Root is tagged null record;
   type Child is new Root with null record;
   Obj : Child;

   X : null or Integer := Standard'Compiler_Version;  --  WT
   Y : null or R := Standard'Compiler_Version;  --  WT
   Z : null or NS := Standard'Target_Name;  --  WT
   T : null or Child := Obj'Super;  --  WT
   function F return null or R is (R'Type_Key);  --  WT
   B : null or Boolean;
begin
   B := R'Bit_Order;  --  WT
   Y := R'Type_Key;  --  WT
end Opt_Attr_Resolved_Reject;
