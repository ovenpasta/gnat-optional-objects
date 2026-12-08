--  Review 5, F2 (review5/s/r/r1.adb): a qualified conditional expression
--  used as the prefix of a selected component is looked through by the
--  renaming and overlapping-actuals rules.

--  Renaming / 'Access / overlap through a conditional expression that is the
--  prefix of a component selection, slice or indexing
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Prefix_Cond is
   type Buf is array (1 .. 64) of Integer;
   type Cell is record
      Data : Buf := (others => 0);
      Left : null or Cell;
   end record;
   X : null or Cell;
   Y : Cell;
   C : Boolean := True;
   procedure Upd (B : in out Buf; Z : in out Cell) is
   begin
      Z := Y;   --  replaces nothing (Z is X._p.all: overwrites, Left released)
      B := (others => 16#5A#);
   end Upd;
   procedure Upd2 (B : Buf; Z : in out Cell) is
   begin
      Z.Left := null;
      Put_Line ("Upd2 read:" & B (1)'Image);
   end Upd2;
begin
   X := Cell'(Data => (others => 1), Left => Cell'(Data => (others => 2), Left => null));
   declare
      R : Buf renames Cell'(if C then X.Left else Y).Data;
   begin
      X.Left := null;
      Put_Line ("Opt_Pin_Prefix_Cond renaming:" & R (1)'Image);
   end;
   X.Left := Cell'(Data => (others => 2), Left => null);
   Upd2 (Cell'(if C then X.Left else Y).Data, X);
   X.Left := Cell'(Data => (others => 2), Left => null);
   null;
   Put_Line ("Opt_Pin_Prefix_Cond overlap done");
end Opt_Pin_Prefix_Cond;

--  TEST: error -gnatX0
--  EXPECT: cannot rename part of optional object
--  EXPECT: is part of an optional object that is (part of) the actual
--  ERRORS: 3
