--  Review 8 (item 4): -gnatG/-gnatD after errors raised Storage_Error in
--  Sprint: the names built to examine the paths of the dependent
--  expressions of a conditional expression (Collect_Dependent_Names) took
--  the dependent expressions themselves, which changed the parent of a
--  member of a list. Now a copy is used.

procedure Opt_Crash_Sprint_Errors is
   type Buf is array (1 .. 4) of Integer;
   type Cell is record
      Data : Buf := (others => 0);
      Left : null or Cell;
   end record;
   X : null or Cell;
   Y : Cell;
   C : Boolean := True;
   V : Integer;
   procedure Upd2 (B : Buf; Z : in out Cell) is null;
begin
   declare
      R : Buf renames Cell'(if C then X.Left else Y).Data;
   begin
      V := R (1);
   end;
   Upd2 (Cell'(if C then X.Left else Y).Data, X);
end Opt_Crash_Sprint_Errors;

--  TEST: error -gnatX0 -gnatG
--  ERRORS: 3
--  EXPECT: cannot rename part of optional object
--  EXPECT: v := r (1);
--  NOT-EXPECT: STORAGE_ERROR

--  TEST: error -gnatX0 -gnatD
--  ERRORS: 3
--  NOT-EXPECT: STORAGE_ERROR
