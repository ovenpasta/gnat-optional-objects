--  Review 8 corpus program (tools/review8/c/src/e27_except.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Exceptions and optional objects: exceptions raised deep inside
--  recursive tree updates and handled at various levels; partial updates
--  that must leave the tree consistent; Constraint_Error from a null
--  dereference handled locally; transactional update on a copy with
--  commit/rollback; exceptions inside aggregates and function results;
--  re-raise through several frames with cleanup of local optionals.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;

procedure Opt_Corpus3_E27_Except is

   type Node is record
      Key   : Integer;
      Val   : Integer;
      Left  : null or Node;
      Right : null or Node;
   end record;

   subtype Tree is null or Node;

   Bad_Value : exception;
   Too_Deep  : exception;

   procedure Insert (T : in out Tree; K, V : Integer; Depth : Natural := 0) is
   begin
      if Depth > 6 then
         raise Too_Deep with "depth" & Depth'Image & " at key" & K'Image;
      end if;
      if T = null then
         if V < 0 then
            raise Bad_Value with "negative value for" & K'Image;
         end if;
         T := Node'(Key => K, Val => V, Left => null, Right => null);
      elsif K < T.Key then
         Insert (T.Left, K, V, Depth + 1);
      elsif K > T.Key then
         Insert (T.Right, K, V, Depth + 1);
      else
         T.Val := V;
      end if;
   end Insert;

   function Size (T : Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   function Sum (T : Tree) return Integer is
     (if T = null then 0 else T.Val + Sum (T.Left) + Sum (T.Right));

   procedure Dump (T : Tree) is
   begin
      if T /= null then
         Dump (T.Left);
         Put (T.Key'Image & ":" & T.Val'Image);
         Dump (T.Right);
      end if;
   end Dump;

   --  scale every value; raises Bad_Value in the middle of the walk when a
   --  value would overflow the limit: the nodes already visited keep their
   --  new value (partial update)

   procedure Scale (T : in out Tree; F : Integer; Limit : Integer) is
   begin
      if T = null then
         return;
      end if;
      Scale (T.Left, F, Limit);
      if T.Val * F > Limit then
         raise Bad_Value with "limit at key" & T.Key'Image;
      end if;
      T.Val := T.Val * F;
      Scale (T.Right, F, Limit);
   end Scale;

   --  transactional version: work on a copy, commit at the end

   procedure Scale_Atomic (T : in out Tree; F : Integer; Limit : Integer; Ok : out Boolean) is
      Work : Tree := T;
   begin
      Scale (Work, F, Limit);
      T := Work;
      Ok := True;
   exception
      when E : Bad_Value =>
         Put_Line ("  rollback: " & Exception_Message (E));
         Ok := False;
   end Scale_Atomic;

   --  null dereference raising Constraint_Error, handled locally

   function Leftmost_Val (T : Tree) return Integer is
      pragma Unsuppress (Access_Check);   --  relies on the null check
   begin
      return Leftmost_Val (T.Left);
   exception
      when Constraint_Error =>
         return T.Val;   --  T.Left was null; T itself is not
   end Leftmost_Val;

   function Safe_Val (T : Tree; Path : String) return Integer is
      pragma Unsuppress (Access_Check);
      Cur : Tree := T;
   begin
      for C of Path loop
         Cur := (if C = 'L' then Cur.Left else Cur.Right);
      end loop;
      return Cur.Val;
   exception
      when Constraint_Error =>
         return -1;
   end Safe_Val;

   --  an exception from a function used in an aggregate

   function Checked (V : Integer) return Integer is
   begin
      if V > 1000 then
         raise Bad_Value with "too big" & V'Image;
      end if;
      return V;
   end Checked;

   function Build (Lo, Hi : Integer) return Tree is
      Mid : constant Integer := (Lo + Hi) / 2;
   begin
      if Lo > Hi then
         return null;
      end if;
      return Node'(Key => Mid, Val => Checked (Mid * Mid),
                   Left => Build (Lo, Mid - 1), Right => Build (Mid + 1, Hi));
   end Build;

   --  re-raise through frames that own local optionals

   procedure Level3 (T : in out Tree) is
      Scratch : Tree := T;
   begin
      Insert (Scratch, 0, 1);
      Insert (T, -5, -5);          --  raises Bad_Value
   end Level3;

   procedure Level2 (T : in out Tree) is
      Local : Tree;
   begin
      Insert (Local, 1, 1);
      Level3 (T);
   exception
      when Bad_Value =>
         Put_Line ("  level2 saw Bad_Value, local size" & Size (Local)'Image & ", re-raising");
         raise;
   end Level2;

   procedure Level1 (T : in out Tree) is
   begin
      Level2 (T);
   exception
      when E : Bad_Value =>
         Put_Line ("  level1 handled: " & Exception_Message (E));
   end Level1;

   Root : Tree;
   Ok   : Boolean;
   Keys : constant array (1 .. 12) of Integer := (50, 30, 70, 20, 40, 60, 80, 10, 25, 35, 45, 65);
begin
   for K of Keys loop
      Insert (Root, K, K / 5);
   end loop;
   Put ("tree:"); Dump (Root); New_Line;

   --  degenerate insertions raise Too_Deep at some point
   begin
      for K in 81 .. 100 loop
         Insert (Root, K, 1);
      end loop;
   exception
      when E : Too_Deep =>
         Put_Line ("too deep: " & Exception_Message (E));
   end;
   Put_Line ("size" & Size (Root)'Image & " sum" & Sum (Root)'Image);

   begin
      Insert (Root, 5, -1);
   exception
      when E : Bad_Value =>
         Put_Line ("rejected: " & Exception_Message (E));
   end;
   Put_Line ("size" & Size (Root)'Image);

   Scale_Atomic (Root, 3, 50, Ok);
   Put_Line ("atomic x3 ok=" & Ok'Image & " sum" & Sum (Root)'Image);
   Scale_Atomic (Root, 2, 100, Ok);
   Put_Line ("atomic x2 ok=" & Ok'Image & " sum" & Sum (Root)'Image);

   begin
      Scale (Root, 10, 200);
   exception
      when E : Bad_Value =>
         Put_Line ("partial: " & Exception_Message (E));
   end;
   Put ("after partial scale:"); Dump (Root); New_Line;

   Put_Line ("leftmost" & Leftmost_Val (Root)'Image
             & " LR" & Safe_Val (Root, "LR")'Image
             & " LLLL" & Safe_Val (Root, "LLLL")'Image
             & " RRRRRRRRRR" & Safe_Val (Root, "RRRRRRRRRR")'Image);

   declare
      Small : Tree := Build (1, 15);
   begin
      Put_Line ("built size" & Size (Small)'Image & " sum" & Sum (Small)'Image);
      Small := Build (20, 40);    --  raises: 32*32 > 1000
      Put_Line ("not reached");
   exception
      when E : Bad_Value =>
         Put_Line ("build failed: " & Exception_Message (E)
                   & "; old tree kept, size" & Size (Small)'Image);
   end;

   Level1 (Root);
   Put_Line ("after levels size" & Size (Root)'Image & " sum" & Sum (Root)'Image);

   --  an exception while a copy of a subtree is being processed in a loop
   declare
      Copy  : Tree;
      Fails : Natural := 0;
   begin
      for I in 1 .. 5 loop
         begin
            Copy := Root.Left;
            Scale (Copy, I, 100);
            Put_Line ("  factor" & I'Image & " ok sum" & Sum (Copy)'Image);
         exception
            when Bad_Value =>
               Fails := Fails + 1;
               Copy := null;
         end;
      end loop;
      Put_Line ("fails" & Fails'Image & " root unchanged sum" & Sum (Root)'Image);
   end;

   --  null dereference on a whole-object conversion
   declare
      pragma Unsuppress (Access_Check);
      Empty : Tree;
      N     : Node := (0, 0, null, null);
   begin
      N := Empty;
      Put_Line ("not reached" & N.Key'Image);
   exception
      when Constraint_Error =>
         Put_Line ("null to Node raised Constraint_Error");
   end;
end Opt_Corpus3_E27_Except;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: tree: 10: 2 20: 4 25: 5 30: 6 35: 7 40: 8 45: 9 50: 10 60: 12 65: 13 70: 14 80: 16
--  OUTPUT: too deep: depth 7 at key 85
--  OUTPUT: size 16 sum 110
--  OUTPUT: rejected: negative value for 5
--  OUTPUT: size 16
--  OUTPUT: atomic x3 ok=TRUE sum 330
--  OUTPUT: atomic x2 ok=TRUE sum 660
--  OUTPUT: partial: limit at key 20
--  OUTPUT: after partial scale: 10: 120 20: 24 25: 30 30: 36 35: 42 40: 48 45: 54 50: 60 60: 72 65: 78 70: 84 80: 96 81: 6 82: 6 83: 6 84: 6
--  OUTPUT: leftmost 120 LR 48 LLLL-1 RRRRRRRRRR-1
--  OUTPUT: built size 15 sum 1240
--  OUTPUT: build failed: too big 1225; old tree kept, size 15
--  OUTPUT:   level2 saw Bad_Value, local size 1, re-raising
--  OUTPUT:   level1 handled: negative value for-5
--  OUTPUT: after levels size 16 sum 768
--  OUTPUT: fails 5 root unchanged sum 768
--  OUTPUT: null to Node raised Constraint_Error

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: tree: 10: 2 20: 4 25: 5 30: 6 35: 7 40: 8 45: 9 50: 10 60: 12 65: 13 70: 14 80: 16
--  OUTPUT: too deep: depth 7 at key 85
--  OUTPUT: size 16 sum 110
--  OUTPUT: rejected: negative value for 5
--  OUTPUT: size 16
--  OUTPUT: atomic x3 ok=TRUE sum 330
--  OUTPUT: atomic x2 ok=TRUE sum 660
--  OUTPUT: partial: limit at key 20
--  OUTPUT: after partial scale: 10: 120 20: 24 25: 30 30: 36 35: 42 40: 48 45: 54 50: 60 60: 72 65: 78 70: 84 80: 96 81: 6 82: 6 83: 6 84: 6
--  OUTPUT: leftmost 120 LR 48 LLLL-1 RRRRRRRRRR-1
--  OUTPUT: built size 15 sum 1240
--  OUTPUT: build failed: too big 1225; old tree kept, size 15
--  OUTPUT:   level2 saw Bad_Value, local size 1, re-raising
--  OUTPUT:   level1 handled: negative value for-5
--  OUTPUT: after levels size 16 sum 768
--  OUTPUT: fails 5 root unchanged sum 768
--  OUTPUT: null to Node raised Constraint_Error
