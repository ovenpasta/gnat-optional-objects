--  A nearer operator with null hides the outer one without null, which is
--  not used instead when the profiles do not conform (8.3, 8.5.4, 12.6)

--  TEST: error -gnatX0
--  ERRORS: 3
--  EXPECT: opt_op_nearer_reject.adb:22:07: error: null inclusion in the profile of "+" at line 21 does not match
--  EXPECT: opt_op_nearer_reject.adb:23:48: error: null inclusion in the profile of "+" at line 21 does not match

procedure Opt_Op_Nearer_Reject is
   type K is range -100 .. 100;

   generic
      type T is range <>;
      with function "+" (L, R : T) return T is <>;
   package G is
   end G;

   function "+" (L, R : K) return K is (22);

   procedure Q is
      function "+" (L, R : null or K) return null or K is (21);
      package I is new G (K);
      function Ren (L, R : K) return K renames "+";
      function Ren2 (L, R : null or K) return null or K renames "+";  --  OK
   begin
      null;
   end Q;
begin
   Q;
end Opt_Op_Nearer_Reject;
