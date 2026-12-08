--  Overlapping actuals (review6 item 3): the exemption of an elementary
--  actual of mode in, read before the call, applies only if it is passed by
--  copy. With an explicitly aliased formal, the actual is passed by
--  reference: passing a part of the value of an optional object with the
--  object for an in out formal is rejected.

procedure Opt_Pin_Byref_Overlap is
   type Rec is record
      Count : aliased Integer := 0;
   end record;
   X : null or Rec;
   procedure Set (O : in out null or Rec; V : Integer) is
   begin
      O := (Count => V);
   end Set;
   procedure Set_Aliased (O : in out null or Rec; V : aliased Integer) is
   begin
      O := (Count => V);
   end Set_Aliased;
begin
   X := (Count => 1);
   Set (X, X.Count);           --  OK, by copy
   Set_Aliased (X, X.Count);   --  ERROR, by reference
end Opt_Pin_Byref_Overlap;

--  TEST: error -gnatX0
--  ERRORS: 2
--  EXPECT: opt_pin_byref_overlap.adb:23:21: error: actual for "V" is part of an optional object
