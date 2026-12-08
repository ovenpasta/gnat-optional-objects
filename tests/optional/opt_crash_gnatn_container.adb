--  Review 8 item 4: with -gnatN, the body of a container instance whose
--  element has an optional part is inlined before the freeze point of the
--  designated type of the wrapper, where the bodies of the wrapper are
--  built: its predefined equality called the equality of the wrapper
--  before gigi had seen it (decl.cc:489). The subprograms of the wrapper
--  are now frozen with the wrapper (review8/fg/repro/gnatN/vn5.adb).

with Ada.Containers.Ordered_Maps;
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Crash_Gnatn_Container is
   type Arr is array (1 .. 2) of Integer;
   type Rec is record
      A : Integer := 0;
      O : null or Arr;
   end record;
   package M is new Ada.Containers.Ordered_Maps (Integer, Rec);
   X, Y : M.Map;
begin
   X.Insert (1, (A => 2, O => Arr'(3, 4)));
   Y := X;
   Put_Line (Boolean'Image (M."=" (X, Y)) & X.Element (1).O (2)'Image);
end Opt_Crash_Gnatn_Container;

--  TEST: run -gnatX0 -gnatN
--  VALGRIND
--  OUTPUT: TRUE 4

--  TEST: run -gnatX0
--  OUTPUT: TRUE 4
