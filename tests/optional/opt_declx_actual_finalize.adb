--  Fuzz seed 530281 (reduced): a declare expression with a constant of an
--  optional type, as an actual of a call in the source of an assignment
--  whose target is a part of an optional object (the source is captured by
--  a renaming): the finalization of the constant was inserted after the
--  declare expression in the list of the actuals (a statement among the
--  actuals: GNAT BUG in gnat_to_gnu_entity, decl.cc:489). Expected: the
--  program compiles, the copy of the tree held by the constant is released.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Declx_Actual_Finalize is
   subtype Str4 is String (1 .. 4);
   type Node is record
      K    : Integer := 0;
      Left : null or Node;
   end record;
   subtype Tree is null or Node;
   type Holder is record
      S : Str4 := "hold";
   end record;
   LH : null or Holder := Holder'(others => <>);
   GT : Tree := Node'(K => 1, Left => Node'(K => 2, Left => null));
   function Sz (T : Tree) return Natural is
     (if T = null then 0 else 1 + Sz (T.Left));
   function Img4 (I : Integer) return Str4 is
      S : constant String := Integer'Image (I) & "   ";
   begin
      return S (1 .. 4);
   end Img4;
begin
   LH.S (2 .. 3) :=
     Str4 (Img4 ((declare C11 : constant Tree := GT; begin Sz (C11)))) (1 .. 2);
   Put_Line (LH.S);
end Opt_Declx_Actual_Finalize;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: h 2d
--  TEST: run -gnatX0 -O2
--  OUTPUT: h 2d
