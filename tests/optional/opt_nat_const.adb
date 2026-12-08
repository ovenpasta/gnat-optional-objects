--  Step 2.3: the designated value of an optional object is a variable only
--  if the object is a variable. Updates through constants, in parameters
--  and components of them are rejected at compile time.

procedure Opt_Nat_Const is
   type Tree is record
      Data        : Integer;
      Left, Right : null or Tree;
   end record;

   type Vec is array (Positive range <>) of Integer;

   procedure Upd (X : in out Integer) is null;
   procedure Upd_T (X : in out Tree) is null;
   procedure Set_T (X : out Tree) is null;
   procedure Upd_O (X : in out null or Tree) is null;

   procedure P (X : null or Tree; V : null or Vec) is
   begin
      X.Data := 1;                 --  ERROR: in parameter
      X.Left.Data := 2;            --  ERROR: component of an in parameter
      X.Left := null;              --  ERROR
      Upd (X.Data);                --  ERROR: actual must be a variable
      Upd_T (X.Left);              --  ERROR
      Set_T (X);                   --  ERROR
      Upd_O (X.Right);             --  ERROR
      V (1) := 0;                  --  ERROR
      V (1 .. 2) := [0, 0];        --  ERROR
   end P;

   C : constant null or Tree := (Data => 1, others => <>);

   procedure Q is
      R : Integer renames C.Data;  --  ERROR: part of an optional object
   begin
      C.Data := 1;                 --  ERROR: constant
      C.Left.Right := null;        --  ERROR
      R := 2;                      --  ERROR: renaming of a constant view
      Upd (C.Left.Data);           --  ERROR
   end Q;

   function F return null or Tree is (C);
begin
   F.Data := 3;                    --  ERROR: function result
   P (C, null);
   Q;
end Opt_Nat_Const;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_const.adb:20:07: error: assignment to "in" mode parameter not allowed
--  EXPECT: opt_nat_const.adb:21:07: error: assignment to "in" mode parameter not allowed
--  EXPECT: opt_nat_const.adb:22:07: error: assignment to "in" mode parameter not allowed
--  EXPECT: opt_nat_const.adb:23:13: error: actual for "X" must be a variable
--  EXPECT: opt_nat_const.adb:24:15: error: actual for "X" must be a variable
--  EXPECT: opt_nat_const.adb:25:14: error: actual for "X" must be a variable
--  EXPECT: opt_nat_const.adb:26:15: error: actual for "X" must be a variable
--  EXPECT: opt_nat_const.adb:27:07: error: assignment to "in" mode parameter not allowed
--  EXPECT: opt_nat_const.adb:28:07: error: left hand side of assignment must be a variable
--  EXPECT: opt_nat_const.adb:34:28: error: cannot rename part of optional object
--  EXPECT: opt_nat_const.adb:36:07: error: left hand side of assignment must be a variable
--  EXPECT: opt_nat_const.adb:37:07: error: left hand side of assignment must be a variable
--  EXPECT: opt_nat_const.adb:38:07: error: left hand side of assignment must be a variable
--  EXPECT: opt_nat_const.adb:39:18: error: actual for "X" must be a variable
--  EXPECT: opt_nat_const.adb:44:04: error: left hand side of assignment must be a variable
--  NOT-EXPECT: _p
--  NOT-EXPECT: NI"
--  ERRORS: 15
