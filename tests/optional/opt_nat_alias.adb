--  Review 3, finding 3 (parent/child aliasing between actuals): a call in
--  which an actual reaches a part of the value of an optional object that
--  is (part of) another actual is rejected when one of the two is out or
--  in out (review3/a/a01.adb cases 8 to 14, e/e03.adb generic Swap): the
--  call could release the value while the formal denoting a part of it
--  exists. Non-static indexes are taken as equal. Pairs of in actuals,
--  siblings and statically distinct indexes are legal.

procedure Opt_Nat_Alias is
   type Tree is record
      Data        : Integer := 0;
      Left, Right : null or Tree;
   end record;
   subtype OT is null or Tree;
   type Arr is array (1 .. 4) of null or Tree;
   type Plain is record
      O : null or Tree;
   end record;

   procedure Swap (A, B : in out null or Tree) is null;
   procedure Assign (A : in out null or Tree; B : null or Tree) is null;
   procedure Read (A, B : null or Tree) is null;
   procedure Set_Int (I : in out Integer; T : null or Tree) is null;
   procedure Upd (T : in out Tree; U : Tree) is null;
   procedure Upd_Plain (P : in out Plain; T : Tree) is null;

   generic
      type E is private;
   procedure Gen_Swap (A, B : in out E);
   procedure Gen_Swap (A, B : in out E) is null;
   procedure Swap_Inst is new Gen_Swap (OT);

   X, Y : null or Tree;
   A    : Arr;
   P    : Plain;
   I, J : Integer := 1;
begin
   Swap (X, X.Left);                    --  ERROR
   Swap (X.Left, X);                    --  ERROR
   Assign (X, X.Left);                  --  ERROR
   Assign (X.Left, X);                  --  ERROR
   Swap (X.Left, X.Left.Right);         --  ERROR
   Set_Int (X.Left.Data, X.Left);       --  ERROR
   Upd (X, X.Left);                     --  ERROR (X converted to X.all)
   Upd_Plain (P, P.O);                  --  ERROR
   Swap (A (I), A (J).Left);            --  ERROR (dynamic indexes)
   Swap_Inst (Y, Y.Left);               --  ERROR

   Swap (X.Left, X.Right);              --  OK, siblings
   Swap (A (1), A (2).Left);            --  OK, static distinct indexes
   Read (X, X.Left);                    --  OK, both in
   Assign (X, Y.Left);                  --  OK, different objects
   Swap (X, X);                         --  OK, no dereference
   Set_Int (I, X.Left);                 --  OK
end Opt_Nat_Alias;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_alias.adb:38:14: error: actual for "B" is part of an optional object that is (part of) the actual for "A"
--  EXPECT: opt_nat_alias.adb:39:11: error: actual for "A" is part of an optional object that is (part of) the actual for "B"
--  EXPECT: opt_nat_alias.adb:40:16: error: actual for "B" is part of an optional object that is (part of) the actual for "A"
--  EXPECT: opt_nat_alias.adb:41:13: error: actual for "A" is part of an optional object that is (part of) the actual for "B"
--  EXPECT: opt_nat_alias.adb:42:
--  EXPECT: opt_nat_alias.adb:43:
--  EXPECT: opt_nat_alias.adb:44:
--  EXPECT: opt_nat_alias.adb:45:
--  EXPECT: opt_nat_alias.adb:46:
--  EXPECT: opt_nat_alias.adb:47:
--  EXPECT: the call could release it while the formal exists
--  NOT-EXPECT: opt_nat_alias.adb:49:
--  NOT-EXPECT: opt_nat_alias.adb:50:
--  NOT-EXPECT: opt_nat_alias.adb:51:
--  NOT-EXPECT: opt_nat_alias.adb:52:
--  NOT-EXPECT: opt_nat_alias.adb:53:
--  NOT-EXPECT: opt_nat_alias.adb:54:
--  ERRORS: 20
