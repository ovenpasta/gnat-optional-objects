--  Corpus 2 (tools/review7/c/src/d36_zipper.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Binary tree zipper: a cursor is the focused subtree plus a path of
--  optional breadcrumbs (each crumb records the direction taken, the
--  parent's label and the sibling subtree that was not taken). Moving
--  down/up/left-sibling, editing the focus, inserting and deleting
--  subtrees, and rebuilding the whole tree from the zipper.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D36_Zipper is

   type Tree is record
      Label       : Integer;
      Left, Right : null or Tree;
   end record;
   subtype Opt_Tree is null or Tree;

   type Direction is (Went_Left, Went_Right);

   type Crumb is record
      Dir     : Direction;
      Label   : Integer;
      Sibling : null or Tree;
      Up      : null or Crumb;
   end record;

   type Zipper is record
      Focus : null or Tree;
      Path  : null or Crumb;
      Depth : Natural := 0;
   end record;

   function Leaf (L : Integer) return Tree is (Tree'(L, null, null));

   function Build (Lo, Hi : Integer) return Opt_Tree is
     (if Lo > Hi then null
      else Tree'((Lo + Hi) / 2, Build (Lo, (Lo + Hi) / 2 - 1),
                 Build ((Lo + Hi) / 2 + 1, Hi)));

   function Image (T : Opt_Tree) return String is
     (if T = null then "."
      elsif T.Left = null and then T.Right = null then T.Label'Image
      else "(" & Image (T.Left) & T.Label'Image & " " & Image (T.Right) & ")");

   function Down_Left (Z : Zipper) return Zipper is
     (Zipper'(Focus => Z.Focus.Left,
              Path  => Crumb'(Went_Left, Z.Focus.Label, Z.Focus.Right, Z.Path),
              Depth => Z.Depth + 1));

   function Down_Right (Z : Zipper) return Zipper is
     (Zipper'(Focus => Z.Focus.Right,
              Path  => Crumb'(Went_Right, Z.Focus.Label, Z.Focus.Left, Z.Path),
              Depth => Z.Depth + 1));

   procedure Up (Z : in out Zipper) is
      Parent : Tree;
   begin
      case Z.Path.Dir is
         when Went_Left =>
            Parent := Tree'(Z.Path.Label, Z.Focus, Z.Path.Sibling);
         when Went_Right =>
            Parent := Tree'(Z.Path.Label, Z.Path.Sibling, Z.Focus);
      end case;
      Z.Focus := Parent;
      Z.Path := Z.Path.Up;
      Z.Depth := Z.Depth - 1;
   end Up;

   procedure To_Sibling (Z : in out Zipper) is
      Tmp : constant Opt_Tree := Z.Focus;
   begin
      Z.Focus := Z.Path.Sibling;
      Z.Path.Sibling := Tmp;
      Z.Path.Dir := (if Z.Path.Dir = Went_Left then Went_Right else Went_Left);
   end To_Sibling;

   function Root (Z : Zipper) return Opt_Tree is
      W : Zipper := Z;
   begin
      while W.Path /= null loop
         Up (W);
      end loop;
      return W.Focus;
   end Root;

   function Sum (T : Opt_Tree) return Integer is
     (if T = null then 0 else T.Label + Sum (T.Left) + Sum (T.Right));

   function Count (T : Opt_Tree) return Natural is
     (if T = null then 0 else 1 + Count (T.Left) + Count (T.Right));

   --  Walk to the leftmost node, recording the labels seen on the path
   procedure Go_Leftmost (Z : in out Zipper) is
   begin
      while Z.Focus /= null and then Z.Focus.Left /= null loop
         Z := Down_Left (Z);
      end loop;
   end Go_Leftmost;

   procedure Map_Path (Z : in out Zipper; Delta_V : Integer) is
      Cur : null or Crumb := Z.Path;
      Acc : null or Crumb;
   begin
      --  Copy the path, adding Delta_V to every crumb label, keeping order
      while Cur /= null loop
         Acc := Crumb'(Cur.Dir, Cur.Label + Delta_V, Cur.Sibling, Acc);
         Cur := Cur.Up;
      end loop;
      Z.Path := null;
      while Acc /= null loop
         Z.Path := Crumb'(Acc.Dir, Acc.Label, Acc.Sibling, Z.Path);
         Acc := Acc.Up;
      end loop;
   end Map_Path;

   Z, Saved : Zipper;
   T        : Opt_Tree;
begin
   Z.Focus := Build (1, 15);
   Put_Line ("tree: " & Image (Z.Focus));
   Put_Line ("sum" & Sum (Z.Focus)'Image & " count" & Count (Z.Focus)'Image);

   Z := Down_Right (Down_Left (Z));
   Put_Line ("focus at depth" & Z.Depth'Image & ": " & Image (Z.Focus));
   Z.Focus.Label := 600;
   Z.Focus.Left := Leaf (55);
   Saved := Z;
   To_Sibling (Z);
   Put_Line ("sibling: " & Image (Z.Focus));
   Z.Focus := null;                       --  delete the sibling subtree
   Up (Z);
   Put_Line ("after up: " & Image (Z.Focus) & " depth" & Z.Depth'Image);
   T := Root (Z);
   Put_Line ("rebuilt: " & Image (T));
   Put_Line ("saved root: " & Image (Root (Saved)));

   Z := Saved;
   Go_Leftmost (Z);
   Put_Line ("leftmost focus" & Z.Focus.Label'Image & " depth" & Z.Depth'Image);
   Z.Focus.Right := Build (100, 102);
   Map_Path (Z, 1000);
   Put_Line ("mapped: " & Image (Root (Z)));

   --  Replace the focus with its own child, then climb back
   Z := Saved;
   Z.Focus := Z.Focus.Left;
   while Z.Path /= null loop
      Up (Z);
   end loop;
   Put_Line ("promoted: " & Image (Z.Focus) & " count" & Count (Z.Focus)'Image);

   --  Grow a long left spine through the zipper, then rebuild
   Z := (Focus => Leaf (0), Path => null, Depth => 0);
   for I in 1 .. 200 loop
      Z.Focus.Left := Leaf (I);
      Z := Down_Left (Z);
   end loop;
   T := Root (Z);
   Put_Line ("spine count" & Count (T)'Image & " sum" & Sum (T)'Image
             & " depth" & Z.Depth'Image);
   Z := (others => <>);
   Saved := (others => <>);
   T := null;
end Opt_Corpus2_D36_Zipper;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: tree: ((( 1 2  3) 4 ( 5 6  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: sum 120 count 15
--  OUTPUT: focus at depth 2: ( 5 6  7)
--  OUTPUT: sibling: ( 1 2  3)
--  OUTPUT: after up: (. 4 ( 55 600  7)) depth 1
--  OUTPUT: rebuilt: ((. 4 ( 55 600  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: saved root: ((( 1 2  3) 4 ( 55 600  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: leftmost focus 55 depth 3
--  OUTPUT: mapped: ((( 1 2  3) 1004 ((. 55 ( 100 101  102)) 1600  7)) 1008 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: promoted: ((( 1 2  3) 4  55) 8 (( 9 10  11) 12 ( 13 14  15))) count 13
--  OUTPUT: spine count 201 sum 20100 depth 200

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: tree: ((( 1 2  3) 4 ( 5 6  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: sum 120 count 15
--  OUTPUT: focus at depth 2: ( 5 6  7)
--  OUTPUT: sibling: ( 1 2  3)
--  OUTPUT: after up: (. 4 ( 55 600  7)) depth 1
--  OUTPUT: rebuilt: ((. 4 ( 55 600  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: saved root: ((( 1 2  3) 4 ( 55 600  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: leftmost focus 55 depth 3
--  OUTPUT: mapped: ((( 1 2  3) 1004 ((. 55 ( 100 101  102)) 1600  7)) 1008 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: promoted: ((( 1 2  3) 4  55) 8 (( 9 10  11) 12 ( 13 14  15))) count 13
--  OUTPUT: spine count 201 sum 20100 depth 200

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: tree: ((( 1 2  3) 4 ( 5 6  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: sum 120 count 15
--  OUTPUT: focus at depth 2: ( 5 6  7)
--  OUTPUT: sibling: ( 1 2  3)
--  OUTPUT: after up: (. 4 ( 55 600  7)) depth 1
--  OUTPUT: rebuilt: ((. 4 ( 55 600  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: saved root: ((( 1 2  3) 4 ( 55 600  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: leftmost focus 55 depth 3
--  OUTPUT: mapped: ((( 1 2  3) 1004 ((. 55 ( 100 101  102)) 1600  7)) 1008 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: promoted: ((( 1 2  3) 4  55) 8 (( 9 10  11) 12 ( 13 14  15))) count 13
--  OUTPUT: spine count 201 sum 20100 depth 200

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: tree: ((( 1 2  3) 4 ( 5 6  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: sum 120 count 15
--  OUTPUT: focus at depth 2: ( 5 6  7)
--  OUTPUT: sibling: ( 1 2  3)
--  OUTPUT: after up: (. 4 ( 55 600  7)) depth 1
--  OUTPUT: rebuilt: ((. 4 ( 55 600  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: saved root: ((( 1 2  3) 4 ( 55 600  7)) 8 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: leftmost focus 55 depth 3
--  OUTPUT: mapped: ((( 1 2  3) 1004 ((. 55 ( 100 101  102)) 1600  7)) 1008 (( 9 10  11) 12 ( 13 14  15)))
--  OUTPUT: promoted: ((( 1 2  3) 4  55) 8 (( 9 10  11) 12 ( 13 14  15))) count 13
--  OUTPUT: spine count 201 sum 20100 depth 200
