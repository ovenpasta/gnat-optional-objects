--  Review 4, items 3 and 4: the renaming rule (C), the 'Access rule and
--  the rule on overlapping actuals (D) look through qualified expressions,
--  conversions, parentheses, the dependent expressions of conditional
--  expressions and the expression of declare expressions
--  (review4/s/c02.adb, c03.adb). Item 5: an actual of mode in of an
--  elementary type is passed by copy and does not overlap (review4/s/
--  o01.adb, Set (X, X.Count)); composite actuals of mode in still do. The
--  legal neighbours are the lines marked OK.

procedure Opt_Nat_Cond_Alias (K : Integer) is
   type Tree is record
      Name : String (1 .. 4) := "abcd";
      A    : aliased Integer := 0;
      D    : Integer := 0;
      Left : null or Tree;
   end record;
   subtype OT is null or Tree;
   type Plain is record
      Name : String (1 .. 4) := "abcd";
      A    : aliased Integer := 0;
   end record;
   X, Y : null or Tree;
   P, Q : Plain;
   G    : access constant Integer;
   function F return Tree is (others => <>);
   procedure Upd (T : in out null or Tree; S : String) is null;
   procedure UpdI (T : in out null or Tree; I : Integer) is null;
   procedure UpdT (T : in out null or Tree; U : Tree) is null;
   R1 : String renames String'(if K = 1 then X.Left.Name else P.Name); -- ERR
   R2 : String renames String'(case K is when 1 => P.Name,
                                          when others => X.Name);   -- ERR
   R3 : String renames String'(declare Z : constant Integer := K;
                               begin X.Name);                       -- ERR
   R4 : String renames String'(if K = 1 then (if K = 2 then P.Name
                                              else (X.Left.Name))
                               else Q.Name);                        -- ERR
   R5 : Tree renames Tree'(if K = 1 then X else F);  --  ERR (X converted)
   R6 : String renames String'(if K = 1 then P.Name else Q.Name);   --  OK
   R7 : String renames String'(if K = 1 then F.Name else Q.Name);   --  OK
   R8 : OT renames OT'(if K = 1 then X else Y);       --  OK (optionals)
begin
   G := Integer'(if K = 1 then X.A else P.A)'Access;             --  ERR
   Upd (X, (if K = 1 then X.Left.Name else P.Name));              --  ERR
   Upd (X, (case K is when 1 => P.Name, when others => X.Name));  --  ERR
   Upd (X, (declare Z : constant Integer := K; begin X.Left.Name)); -- ERR
   Upd (X, String'(if K = 1 then X.Name else "xyzw"));            --  ERR
   UpdT (X, (if K = 1 then X.Left else F));        --  ERR (converted)
   Upd (X, X.Name);                                --  ERR (composite in)
   Upd (X, (if K = 1 then Y.Name else P.Name));                   --  OK
   Upd (X, (if K = 1 then X.Left.D'Image else "abc"));            --  OK
   UpdI (X, (if K = 1 then X.Left.D else 0));      --  OK (by copy)
   UpdI (X, X.D);                                  --  OK (by copy)
   UpdI (X, Integer'(X.Left.D));                   --  OK (by copy)
   UpdI (X.Left, X.Left.Left.D);                   --  OK (by copy)
end Opt_Nat_Cond_Alias;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_cond_alias.adb:29:30: error: cannot rename part of optional object
--  EXPECT: opt_nat_cond_alias.adb:30:30: error: cannot rename part of optional object
--  EXPECT: opt_nat_cond_alias.adb:32:30: error: cannot rename part of optional object
--  EXPECT: opt_nat_cond_alias.adb:34:30: error: cannot rename part of optional object
--  EXPECT: opt_nat_cond_alias.adb:37:26: error: cannot rename part of optional object
--  EXPECT: opt_nat_cond_alias.adb:42:16: error: cannot take access of part of optional object
--  EXPECT: opt_nat_cond_alias.adb:43:13: error: actual for "S" is part of an optional object that is (part of) the actual for "T"
--  EXPECT: opt_nat_cond_alias.adb:44:13: error: actual for "S" is part of an optional object that is (part of) the actual for "T"
--  EXPECT: opt_nat_cond_alias.adb:45:13: error: actual for "S" is part of an optional object that is (part of) the actual for "T"
--  EXPECT: opt_nat_cond_alias.adb:46:18: error: actual for "S" is part of an optional object that is (part of) the actual for "T"
--  EXPECT: opt_nat_cond_alias.adb:47:14: error: actual for "U" is part of an optional object that is (part of) the actual for "T"
--  EXPECT: opt_nat_cond_alias.adb:48:13: error: actual for "S" is part of an optional object that is (part of) the actual for "T"
--  EXPECT: the call could release it while the formal exists
--  NOT-EXPECT: opt_nat_cond_alias.adb:38:
--  NOT-EXPECT: opt_nat_cond_alias.adb:39:
--  NOT-EXPECT: opt_nat_cond_alias.adb:40:
--  NOT-EXPECT: opt_nat_cond_alias.adb:49:
--  NOT-EXPECT: opt_nat_cond_alias.adb:50:
--  NOT-EXPECT: opt_nat_cond_alias.adb:51:
--  NOT-EXPECT: opt_nat_cond_alias.adb:52:
--  NOT-EXPECT: opt_nat_cond_alias.adb:53:
--  NOT-EXPECT: opt_nat_cond_alias.adb:54:
--  ERRORS: 18
