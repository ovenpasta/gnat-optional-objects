--  Review 8 corpus program (tools/review8/c/src/e25_minimax.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Tic-tac-toe with an explicit game tree: each node holds a board, the
--  move that led to it, a score, an optional first child and an optional
--  next sibling. The tree is built to a depth limit, scored by minimax
--  (in place, on in out subtrees), the best move is chosen, the tree is
--  pruned to the chosen subtree (re-rooting by assigning a part of the
--  root to the root) and regrown as the game proceeds.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E25_Minimax is

   type Mark is (Empty, X, O);
   type Board is array (1 .. 9) of Mark;

   type Game_Node is record
      B        : Board;
      Move     : Natural := 0;
      To_Play  : Mark := X;
      Score    : Integer := 0;
      Child    : null or Game_Node;
      Sibling  : null or Game_Node;
   end record;
   subtype Tree is null or Game_Node;

   Lines : constant array (1 .. 8, 1 .. 3) of Positive :=
     ((1, 2, 3), (4, 5, 6), (7, 8, 9), (1, 4, 7), (2, 5, 8), (3, 6, 9),
      (1, 5, 9), (3, 5, 7));

   function Winner (B : Board) return Mark is
   begin
      for L in Lines'Range (1) loop
         if B (Lines (L, 1)) /= Empty
           and then B (Lines (L, 1)) = B (Lines (L, 2))
           and then B (Lines (L, 2)) = B (Lines (L, 3))
         then
            return B (Lines (L, 1));
         end if;
      end loop;
      return Empty;
   end Winner;

   function Full (B : Board) return Boolean is
     (for all C of B => C /= Empty);

   function Other (M : Mark) return Mark is (if M = X then O else X);

   Nodes_Built : Natural := 0;

   procedure Expand (T : in out Game_Node; Depth : Natural) is
      Last : Tree;
   begin
      if Depth = 0 or else Winner (T.B) /= Empty or else Full (T.B) then
         return;
      end if;
      --  build children in reverse so that the list is in move order
      for Sq in reverse 1 .. 9 loop
         if T.B (Sq) = Empty then
            declare
               C : Game_Node := (B => T.B, Move => Sq,
                                 To_Play => Other (T.To_Play),
                                 Score => 0, Child => null, Sibling => null);
            begin
               C.B (Sq) := T.To_Play;
               Nodes_Built := Nodes_Built + 1;
               Expand (C, Depth - 1);
               C.Sibling := Last;
               Last := C;
            end;
         end if;
      end loop;
      T.Child := Last;
   end Expand;

   procedure Expand_Leaves (T : in out Tree; Depth : Natural) is
   begin
      if T = null then
         return;
      end if;
      if T.Child = null then
         Expand (T, Depth);
      else
         Expand_Leaves (T.Child, Depth);
      end if;
      Expand_Leaves (T.Sibling, Depth);
   end Expand_Leaves;

   function Static_Score (B : Board) return Integer is
      W : constant Mark := Winner (B);
   begin
      if W = X then
         return 10;
      elsif W = O then
         return -10;
      else
         return 0;
      end if;
   end Static_Score;

   procedure Minimax (T : in out Tree) is
      Cur  : Tree;
      Best : Integer;
   begin
      if T = null then
         return;
      end if;
      if T.Child = null then
         T.Score := Static_Score (T.B);
      else
         Minimax (T.Child);
         Best := (if T.To_Play = X then Integer'First else Integer'Last);
         Cur := T.Child;
         while Cur /= null loop
            if T.To_Play = X then
               Best := Integer'Max (Best, Cur.Score);
            else
               Best := Integer'Min (Best, Cur.Score);
            end if;
            Cur := Cur.Sibling;
         end loop;
         T.Score := Best;
      end if;
      Minimax (T.Sibling);
   end Minimax;

   function Count (T : Tree) return Natural is
     (if T = null then 0 else 1 + Count (T.Child) + Count (T.Sibling));

   --  re-root: keep only the child that made move Sq
   procedure Choose (T : in out Tree; Sq : Positive) is
   begin
      while T.Child /= null and then T.Child.Move /= Sq loop
         T.Child := T.Child.Sibling;
      end loop;
      T := T.Child;
      T.Sibling := null;
   end Choose;

   function Best_Move (T : Tree) return Natural is
      Cur  : Tree := T.Child;
      Best : Natural := 0;
      Val  : Integer := 0;
   begin
      while Cur /= null loop
         if Best = 0
           or else (T.To_Play = X and then Cur.Score > Val)
           or else (T.To_Play = O and then Cur.Score < Val)
         then
            Best := Cur.Move;
            Val := Cur.Score;
         end if;
         Cur := Cur.Sibling;
      end loop;
      return Best;
   end Best_Move;

   procedure Show (B : Board) is
      Sym : constant array (Mark) of Character := ('.', 'X', 'O');
   begin
      for R in 0 .. 2 loop
         Put ("  ");
         for C in 1 .. 3 loop
            Put (Sym (B (R * 3 + C)));
         end loop;
         New_Line;
      end loop;
   end Show;

   Root : Tree := Game_Node'(B => (others => Empty), others => <>);
   Move : Natural;
   Turn : Natural := 0;
begin
   --  start from a position with two moves made to keep the tree small
   Root.B (5) := X;
   Root.B (1) := O;
   Root.To_Play := X;
   Expand (Root, 4);
   Put_Line ("built" & Nodes_Built'Image & " count" & Count (Root)'Image);
   loop
      Minimax (Root);
      Move := Best_Move (Root);
      exit when Move = 0;
      Turn := Turn + 1;
      Put_Line ("turn" & Turn'Image & ": " & Root.To_Play'Image & " plays" &
                Move'Image & " (score" & Root.Score'Image & ")");
      Choose (Root, Move);
      Show (Root.B);
      exit when Winner (Root.B) /= Empty or else Full (Root.B);
      Nodes_Built := 0;
      Expand_Leaves (Root, 2);
      Put_Line ("  subtree" & Count (Root)'Image & " new" &
                Nodes_Built'Image);
   end loop;
   Put_Line ("result: " & (case Winner (Root.B) is
                             when X => "X wins",
                             when O => "O wins",
                             when Empty => "draw"));
end Opt_Corpus3_E25_Minimax;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: built 979 count 980
--  OUTPUT: turn 1: X plays 2 (score 0)
--  OUTPUT:   OX.
--  OUTPUT:   .X.
--  OUTPUT:   ...
--  OUTPUT:   subtree 779 new 642
--  OUTPUT: turn 2: O plays 8 (score 0)
--  OUTPUT:   OX.
--  OUTPUT:   .X.
--  OUTPUT:   .O.
--  OUTPUT:   subtree 258 new 76
--  OUTPUT: turn 3: X plays 4 (score 0)
--  OUTPUT:   OX.
--  OUTPUT:   XX.
--  OUTPUT:   .O.
--  OUTPUT:   subtree 51 new 0
--  OUTPUT: turn 4: O plays 6 (score 0)
--  OUTPUT:   OX.
--  OUTPUT:   XXO
--  OUTPUT:   .O.
--  OUTPUT:   subtree 16 new 0
--  OUTPUT: turn 5: X plays 3 (score 0)
--  OUTPUT:   OXX
--  OUTPUT:   XXO
--  OUTPUT:   .O.
--  OUTPUT:   subtree 5 new 0
--  OUTPUT: turn 6: O plays 7 (score 0)
--  OUTPUT:   OXX
--  OUTPUT:   XXO
--  OUTPUT:   OO.
--  OUTPUT:   subtree 2 new 0
--  OUTPUT: turn 7: X plays 9 (score 0)
--  OUTPUT:   OXX
--  OUTPUT:   XXO
--  OUTPUT:   OOX
--  OUTPUT: result: draw

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: built 979 count 980
--  OUTPUT: turn 1: X plays 2 (score 0)
--  OUTPUT:   OX.
--  OUTPUT:   .X.
--  OUTPUT:   ...
--  OUTPUT:   subtree 779 new 642
--  OUTPUT: turn 2: O plays 8 (score 0)
--  OUTPUT:   OX.
--  OUTPUT:   .X.
--  OUTPUT:   .O.
--  OUTPUT:   subtree 258 new 76
--  OUTPUT: turn 3: X plays 4 (score 0)
--  OUTPUT:   OX.
--  OUTPUT:   XX.
--  OUTPUT:   .O.
--  OUTPUT:   subtree 51 new 0
--  OUTPUT: turn 4: O plays 6 (score 0)
--  OUTPUT:   OX.
--  OUTPUT:   XXO
--  OUTPUT:   .O.
--  OUTPUT:   subtree 16 new 0
--  OUTPUT: turn 5: X plays 3 (score 0)
--  OUTPUT:   OXX
--  OUTPUT:   XXO
--  OUTPUT:   .O.
--  OUTPUT:   subtree 5 new 0
--  OUTPUT: turn 6: O plays 7 (score 0)
--  OUTPUT:   OXX
--  OUTPUT:   XXO
--  OUTPUT:   OO.
--  OUTPUT:   subtree 2 new 0
--  OUTPUT: turn 7: X plays 9 (score 0)
--  OUTPUT:   OXX
--  OUTPUT:   XXO
--  OUTPUT:   OOX
--  OUTPUT: result: draw
