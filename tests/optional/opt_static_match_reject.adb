--  A comparison with null of a deferred constant whose completion has another
--  subtype: the compiler reported the error and did not terminate

procedure Opt_Static_Match_Reject is
   subtype O is null or Integer;
   package P is
      C : constant O;
   private
      C : constant null or Positive := null;
   end P;
   B : Boolean := P.C = null;
   D : Boolean := null /= P.C;
begin
   null;
end Opt_Static_Match_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_static_match_reject.adb:9:07: error: subtype does not statically match deferred declaration at line 7
--  ERRORS: 1
