--  Interference check (pins), review6 item 14: the dereferences of a same
--  name in a region share the slot of their pin (the block pinned by the
--  first one cannot be released or replaced, so the name designates it in
--  the others too). After an implicit release of that block (the
--  assignment of a record extension that owns the optional object, whose
--  finalization detaches the block and raises Program_Error), handled by
--  the program, and a new value, the name designates another block: the
--  next dereference raises Program_Error and keeps the pin of the first
--  one (whose reference may still be live), instead of moving the slot to
--  the new block (which removed the last pin of the detached block and
--  freed it). The detached block is freed at the end of the region.
--  Review7 FP1: here both dereferences are actuals of function calls with
--  an Integer result, and their pins are removed when each call returns:
--  F1 has returned (its reference into the detached block is dead) when
--  F2 reads E.O, now the new block, so the statement completes (R = 6) and
--  the detached block is freed when F1 returns.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Shared_Slot is
   type Arr is array (1 .. 64) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   type Base is tagged record
      I : Integer := 0;
   end record;
   type Ext is new Base with record
      O : null or Rec;
   end record;
   E : Ext;

   function F1 (A : Arr) return Integer is
   begin
      begin
         E := (I => 2, O => null);
      exception
         when Program_Error => Put_Line ("F1: Program_Error handled");
      end;
      E.O := Rec'(A => (others => 5));
      return A (1);
   end F1;

   function F2 (A : Arr) return Integer is (A (1));

   R : Integer;
begin
   E.O := Rec'(others => <>);
   begin
      R := F1 (E.O.A) + F2 (E.O.A);
      Put_Line ("R =" & R'Image);
   exception
      when Program_Error => Put_Line ("statement: Program_Error");
   end;
   Put_Line ("E.O.A (1) =" & E.O.A (1)'Image);
   E.O := null;
end Opt_Pin_Shared_Slot;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: F1: Program_Error handled
--  OUTPUT: R = 6
--  OUTPUT: E.O.A (1) = 5

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: F1: Program_Error handled
--  OUTPUT: R = 6
--  OUTPUT: E.O.A (1) = 5
