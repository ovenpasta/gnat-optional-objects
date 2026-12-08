--  Review 3, finding 2 (dangling views): a renaming of a part of the value
--  of an optional object, and 'Access, 'Unchecked_Access and
--  'Unrestricted_Access of such a part, are rejected (review3/c/c02.adb):
--  the value could be released while the view exists. The legal neighbours
--  are in opt_nat_rename_ok.adb.

procedure Opt_Nat_Rename is
   type Tree is record
      Data        : Integer := 0;
      A           : aliased Integer := 0;
      Left, Right : null or Tree;
   end record;
   subtype OT is null or Tree;
   type Int_Acc is access all Integer;

   G : Int_Acc;
   X : null or Tree := (Data => 1, A => 2, Left => null, Right => null);

   function F return null or Tree is (X);

   R1 : Integer renames X.Data;                       --  ERROR
   R2 : Tree renames X;                               --  ERROR
   R3 : OT renames X.Left;                            --  ERROR
   R4 : Integer renames F.Data;                       --  ERROR
   R5 : Integer renames R3.Data;                      --  ERROR
begin
   G := X.A'Access;                                   --  ERROR
   G := X.A'Unchecked_Access;                         --  ERROR
   G := X.Left.A'Unrestricted_Access;                 --  ERROR
   declare
      R6 : Integer renames X.Left.Right.Data;         --  ERROR
   begin
      null;
   end;
end Opt_Nat_Rename;

--  TEST: error -gnatX0
--  EXPECT: opt_nat_rename.adb:21:26: error: cannot rename part of optional object
--  EXPECT: opt_nat_rename.adb:22:22: error: cannot rename part of optional object
--  EXPECT: opt_nat_rename.adb:23:21: error: cannot rename part of optional object
--  EXPECT: opt_nat_rename.adb:24:26: error: cannot rename part of optional object
--  EXPECT: opt_nat_rename.adb:25:27: error: cannot rename part of optional object
--  EXPECT: opt_nat_rename.adb:27:10: error: cannot take access of part of optional object
--  EXPECT: opt_nat_rename.adb:28:10: error: cannot take access of part of optional object
--  EXPECT: opt_nat_rename.adb:29:15: error: cannot take access of part of optional object
--  EXPECT: opt_nat_rename.adb:31:40: error: cannot rename part of optional object
--  ERRORS: 9
--  NOT-EXPECT: _p
--  NOT-EXPECT: NI"
