--  Review 8 corpus program (tools/review8/c/src/e20_kdtree.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  2-D kd-tree: balanced build from an array by median selection
--  (recursive, sorting slices), insertion, nearest neighbour with
--  pruning, range counting / reporting, deletion by rebuild of a
--  subtree, k nearest via repeated exclusion.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E20_Kdtree is

   type Point is record
      X, Y : Integer;
      Name : Character;
   end record;

   type Point_Array is array (Positive range <>) of Point;

   type Axis is (By_X, By_Y);

   type Node is record
      P     : Point;
      Split : Axis;
      Left  : null or Node;
      Right : null or Node;
   end record;

   subtype Tree is null or Node;

   function Coord (P : Point; A : Axis) return Integer is
     (if A = By_X then P.X else P.Y);

   function Other (A : Axis) return Axis is (if A = By_X then By_Y else By_X);

   procedure Sort (A : in out Point_Array; Ax : Axis) is
   begin
      for I in A'First + 1 .. A'Last loop
         declare
            Key : constant Point := A (I);
            J   : Natural := I;
         begin
            while J > A'First and then
              (Coord (A (J - 1), Ax) > Coord (Key, Ax)
               or else (Coord (A (J - 1), Ax) = Coord (Key, Ax)
                        and then A (J - 1).Name > Key.Name))
            loop
               A (J) := A (J - 1);
               J := J - 1;
            end loop;
            A (J) := Key;
         end;
      end loop;
   end Sort;

   function Build (Pts : Point_Array; Ax : Axis) return Tree is
   begin
      if Pts'Length = 0 then
         return null;
      end if;
      declare
         S : Point_Array := Pts;
         M : Positive;
      begin
         Sort (S, Ax);
         M := S'First + S'Length / 2;
         return Node'(P     => S (M),
                      Split => Ax,
                      Left  => Build (S (S'First .. M - 1), Other (Ax)),
                      Right => Build (S (M + 1 .. S'Last), Other (Ax)));
      end;
   end Build;

   procedure Insert (T : in out Tree; P : Point; Ax : Axis := By_X) is
   begin
      if T = null then
         T := Node'(P => P, Split => Ax, Left => null, Right => null);
      elsif Coord (P, T.Split) < Coord (T.P, T.Split) then
         Insert (T.Left, P, Other (T.Split));
      else
         Insert (T.Right, P, Other (T.Split));
      end if;
   end Insert;

   function Dist2 (A, B : Point) return Natural is
     ((A.X - B.X) ** 2 + (A.Y - B.Y) ** 2);

   Visited : Natural := 0;

   procedure Nearest (T : Tree; Q : Point; Exclude : String;
                      Best : in out Point; Best_D : in out Natural) is
   begin
      if T = null then
         return;
      end if;
      Visited := Visited + 1;
      declare
         D    : constant Natural := Dist2 (T.P, Q);
         Diff : constant Integer := Coord (Q, T.Split) - Coord (T.P, T.Split);
         Excluded : Boolean := False;
      begin
         for C of Exclude loop
            if C = T.P.Name then
               Excluded := True;
            end if;
         end loop;
         if not Excluded and then
           (D < Best_D or else (D = Best_D and then T.P.Name < Best.Name))
         then
            Best := T.P;
            Best_D := D;
         end if;
         if Diff < 0 then
            Nearest (T.Left, Q, Exclude, Best, Best_D);
            if Diff * Diff <= Best_D then
               Nearest (T.Right, Q, Exclude, Best, Best_D);
            end if;
         else
            Nearest (T.Right, Q, Exclude, Best, Best_D);
            if Diff * Diff <= Best_D then
               Nearest (T.Left, Q, Exclude, Best, Best_D);
            end if;
         end if;
      end;
   end Nearest;

   function In_Box (P : Point; X0, Y0, X1, Y1 : Integer) return Boolean is
     (P.X in X0 .. X1 and then P.Y in Y0 .. Y1);

   function Count_Range (T : Tree; X0, Y0, X1, Y1 : Integer) return Natural is
   begin
      if T = null then
         return 0;
      end if;
      declare
         Lo : constant Integer := (if T.Split = By_X then X0 else Y0);
         Hi : constant Integer := (if T.Split = By_X then X1 else Y1);
         C  : constant Integer := Coord (T.P, T.Split);
         N  : Natural := (if In_Box (T.P, X0, Y0, X1, Y1) then 1 else 0);
      begin
         if Lo < C then
            N := N + Count_Range (T.Left, X0, Y0, X1, Y1);
         end if;
         if Hi >= C then
            N := N + Count_Range (T.Right, X0, Y0, X1, Y1);
         end if;
         return N;
      end;
   end Count_Range;

   procedure Report_Range (T : Tree; X0, Y0, X1, Y1 : Integer) is
   begin
      if T /= null then
         Report_Range (T.Left, X0, Y0, X1, Y1);
         if In_Box (T.P, X0, Y0, X1, Y1) then
            Put (" " & T.P.Name);
         end if;
         Report_Range (T.Right, X0, Y0, X1, Y1);
      end if;
   end Report_Range;

   function Size (T : Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   function Height (T : Tree) return Natural is
     (if T = null then 0 else 1 + Natural'Max (Height (T.Left), Height (T.Right)));

   procedure Collect (T : Tree; Into : in out Point_Array; Last : in out Natural;
                      Skip : Character) is
   begin
      if T /= null then
         Collect (T.Left, Into, Last, Skip);
         if T.P.Name /= Skip then
            Last := Last + 1;
            Into (Last) := T.P;
         end if;
         Collect (T.Right, Into, Last, Skip);
      end if;
   end Collect;

   --  delete by rebuilding the subtree rooted at the matching node

   procedure Delete (T : in out Tree; Name : Character; Found : out Boolean) is
   begin
      Found := False;
      if T = null then
         return;
      end if;
      if T.P.Name = Name then
         declare
            Buf  : Point_Array (1 .. Size (T));
            Last : Natural := 0;
            Ax   : constant Axis := T.Split;
         begin
            Collect (T, Buf, Last, Name);
            T := Build (Buf (1 .. Last), Ax);
            Found := True;
         end;
      else
         Delete (T.Left, Name, Found);
         if not Found then
            Delete (T.Right, Name, Found);
         end if;
      end if;
   end Delete;

   Pts : constant Point_Array :=
     ((2, 3, 'a'), (5, 4, 'b'), (9, 6, 'c'), (4, 7, 'd'), (8, 1, 'e'),
      (7, 2, 'f'), (1, 9, 'g'), (6, 8, 'h'), (3, 3, 'i'), (0, 0, 'j'),
      (10, 10, 'k'), (5, 5, 'l'), (6, 3, 'm'), (2, 8, 'n'), (9, 9, 'o'));

   Kd : Tree := Build (Pts, By_X);
   B  : Point;
   BD : Natural;
   Found : Boolean;

   procedure Query (Q : Point; Excl : String := "") is
   begin
      B := (0, 0, '?');
      BD := Natural'Last;
      Visited := 0;
      Nearest (Kd, Q, Excl, B, BD);
      Put_Line ("nearest to (" & Q.X'Image & "," & Q.Y'Image & ") excluding """
                & Excl & """: " & B.Name & " d2=" & BD'Image);
   end Query;
begin
   Put_Line ("size" & Size (Kd)'Image & " height" & Height (Kd)'Image
             & " root " & Kd.P.Name);
   Query ((5, 5, ' '));
   Query ((5, 5, ' '), "l");
   Query ((0, 10, ' '));
   Query ((8, 2, ' '), "ef");

   --  three nearest by repeated exclusion
   declare
      Excl : String (1 .. 3) := "   ";
   begin
      for I in 1 .. 3 loop
         Query ((6, 6, ' '), Excl (1 .. I - 1));
         Excl (I) := B.Name;
      end loop;
      Put_Line ("3-nearest of (6,6): " & Excl);
   end;

   Put_Line ("in [2,6]x[2,6]:" & Count_Range (Kd, 2, 2, 6, 6)'Image);
   Put ("points:"); Report_Range (Kd, 2, 2, 6, 6); New_Line;

   Insert (Kd, (4, 4, 'p'));
   Insert (Kd, (4, 5, 'q'));
   Insert (Kd, (11, 0, 'r'));
   Put_Line ("after insert size" & Size (Kd)'Image & " in box"
             & Count_Range (Kd, 2, 2, 6, 6)'Image);
   Query ((4, 4, ' '), "p");

   Delete (Kd, 'b', Found);
   Put_Line ("delete b: " & Found'Image & " size" & Size (Kd)'Image);
   Delete (Kd, Kd.P.Name, Found);
   Put_Line ("delete root: " & Found'Image & " size" & Size (Kd)'Image
             & " new root " & Kd.P.Name);
   Delete (Kd, 'z', Found);
   Put_Line ("delete z: " & Found'Image);
   Put ("all:"); Report_Range (Kd, -100, -100, 100, 100); New_Line;
   Query ((5, 5, ' '));

   declare
      Left_Half : constant Tree := Kd.Left;
   begin
      Kd := Left_Half;
      Put_Line ("left half size" & Size (Kd)'Image);
   end;
end Opt_Corpus3_E20_Kdtree;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: size 15 height 4 root l
--  OUTPUT: nearest to ( 5, 5) excluding "": l d2= 0
--  OUTPUT: nearest to ( 5, 5) excluding "l": b d2= 1
--  OUTPUT: nearest to ( 0, 10) excluding "": g d2= 2
--  OUTPUT: nearest to ( 8, 2) excluding "ef": m d2= 5
--  OUTPUT: nearest to ( 6, 6) excluding "": l d2= 2
--  OUTPUT: nearest to ( 6, 6) excluding "l": h d2= 4
--  OUTPUT: nearest to ( 6, 6) excluding "lh": b d2= 5
--  OUTPUT: 3-nearest of (6,6): lhb
--  OUTPUT: in [2,6]x[2,6]: 5
--  OUTPUT: points: a i b l m
--  OUTPUT: after insert size 18 in box 7
--  OUTPUT: nearest to ( 4, 4) excluding "p": b d2= 1
--  OUTPUT: delete b: TRUE size 17
--  OUTPUT: delete root: TRUE size 16 new root h
--  OUTPUT: delete z: FALSE
--  OUTPUT: all: j a i p q g n d h f e r m c o k
--  OUTPUT: nearest to ( 5, 5) excluding "": q d2= 1
--  OUTPUT: left half size 8

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: size 15 height 4 root l
--  OUTPUT: nearest to ( 5, 5) excluding "": l d2= 0
--  OUTPUT: nearest to ( 5, 5) excluding "l": b d2= 1
--  OUTPUT: nearest to ( 0, 10) excluding "": g d2= 2
--  OUTPUT: nearest to ( 8, 2) excluding "ef": m d2= 5
--  OUTPUT: nearest to ( 6, 6) excluding "": l d2= 2
--  OUTPUT: nearest to ( 6, 6) excluding "l": h d2= 4
--  OUTPUT: nearest to ( 6, 6) excluding "lh": b d2= 5
--  OUTPUT: 3-nearest of (6,6): lhb
--  OUTPUT: in [2,6]x[2,6]: 5
--  OUTPUT: points: a i b l m
--  OUTPUT: after insert size 18 in box 7
--  OUTPUT: nearest to ( 4, 4) excluding "p": b d2= 1
--  OUTPUT: delete b: TRUE size 17
--  OUTPUT: delete root: TRUE size 16 new root h
--  OUTPUT: delete z: FALSE
--  OUTPUT: all: j a i p q g n d h f e r m c o k
--  OUTPUT: nearest to ( 5, 5) excluding "": q d2= 1
--  OUTPUT: left half size 8
