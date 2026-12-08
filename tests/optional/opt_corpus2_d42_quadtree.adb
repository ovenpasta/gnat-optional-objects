--  Corpus 2 (tools/review7/c/src/d42_quadtree.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Point quad-tree: each node covers a square region and holds up to
--  Capacity points in a bucket; when full it subdivides into four optional
--  children (array (1 .. 4) of null or Quad). Insert, range query
--  (counting points in a rectangle), nearest-neighbour search, removal
--  with collapse of empty children, and moving a whole quadrant subtree
--  into a second tree.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D42_Quadtree is

   Capacity : constant := 4;

   type Point is record
      X, Y : Integer;
   end record;

   type Bucket is array (1 .. Capacity) of Point;

   type Quad;
   type Quadrants is array (1 .. 4) of null or Quad;

   type Quad is record
      X0, Y0, Size : Integer;            --  covers [X0, X0+Size) x [Y0, Y0+Size)
      Count        : Natural := 0;
      Pts          : Bucket := (others => (0, 0));
      Kids         : Quadrants;
      Split        : Boolean := False;
   end record;

   subtype Tree is null or Quad;

   function Which (Q : Quad; P : Point) return Positive is
      Half : constant Integer := Q.Size / 2;
   begin
      return (if P.X < Q.X0 + Half then 1 else 2)
           + (if P.Y < Q.Y0 + Half then 0 else 2);
   end Which;

   function Child_Region (Q : Quad; K : Positive) return Quad is
      Half : constant Integer := Q.Size / 2;
   begin
      return Quad'(X0 => Q.X0 + (if K in 2 | 4 then Half else 0),
                   Y0 => Q.Y0 + (if K in 3 | 4 then Half else 0),
                   Size => Half, others => <>);
   end Child_Region;

   procedure Insert (Q : in out Quad; P : Point) is
   begin
      if not Q.Split then
         if Q.Count < Capacity or else Q.Size <= 1 then
            if Q.Count < Capacity then
               Q.Count := Q.Count + 1;
               Q.Pts (Q.Count) := P;
            end if;
            return;
         end if;
         --  subdivide and push the bucket down
         Q.Split := True;
         for K in 1 .. 4 loop
            Q.Kids (K) := Child_Region (Q, K);
         end loop;
         for I in 1 .. Q.Count loop
            Insert (Q.Kids (Which (Q, Q.Pts (I))), Q.Pts (I));
         end loop;
         Q.Count := 0;
      end if;
      declare
         K : constant Positive := Which (Q, P);
      begin
         if Q.Kids (K) = null then
            Q.Kids (K) := Child_Region (Q, K);
         end if;
         Insert (Q.Kids (K), P);
      end;
   end Insert;

   function Overlaps (Q : Quad; X1, Y1, X2, Y2 : Integer) return Boolean is
     (Q.X0 <= X2 and then X1 < Q.X0 + Q.Size and then Q.Y0 <= Y2 and then Y1 < Q.Y0 + Q.Size);

   function Count_In (T : Tree; X1, Y1, X2, Y2 : Integer) return Natural is
      N : Natural := 0;
   begin
      if T = null or else not Overlaps (T, X1, Y1, X2, Y2) then
         return 0;
      end if;
      for I in 1 .. T.Count loop
         if T.Pts (I).X in X1 .. X2 and then T.Pts (I).Y in Y1 .. Y2 then
            N := N + 1;
         end if;
      end loop;
      for K of T.Kids loop
         N := N + Count_In (K, X1, Y1, X2, Y2);
      end loop;
      return N;
   end Count_In;

   function Total (T : Tree) return Natural is
     (if T = null then 0
      else T.Count + Total (T.Kids (1)) + Total (T.Kids (2))
           + Total (T.Kids (3)) + Total (T.Kids (4)));

   function Dist2 (A, B : Point) return Natural is
     ((A.X - B.X) ** 2 + (A.Y - B.Y) ** 2);

   procedure Nearest (T : Tree; P : Point; Best : in out Point; Best_D : in out Natural) is
   begin
      if T = null then
         return;
      end if;
      --  prune when the region is farther than the best distance
      declare
         DX : constant Integer := Integer'Max (0, Integer'Max (T.X0 - P.X, P.X - (T.X0 + T.Size - 1)));
         DY : constant Integer := Integer'Max (0, Integer'Max (T.Y0 - P.Y, P.Y - (T.Y0 + T.Size - 1)));
      begin
         if DX * DX + DY * DY > Best_D then
            return;
         end if;
      end;
      for I in 1 .. T.Count loop
         if Dist2 (T.Pts (I), P) < Best_D then
            Best_D := Dist2 (T.Pts (I), P);
            Best := T.Pts (I);
         end if;
      end loop;
      if T.Split then
         --  visit the quadrant containing P first
         Nearest (T.Kids (Which (T, P)), P, Best, Best_D);
         for K in 1 .. 4 loop
            if K /= Which (T, P) then
               Nearest (T.Kids (K), P, Best, Best_D);
            end if;
         end loop;
      end if;
   end Nearest;

   procedure Remove (T : in out Tree; P : Point; Found : in out Boolean) is
   begin
      if T = null or else Found then
         return;
      end if;
      for I in 1 .. T.Count loop
         if T.Pts (I) = P then
            T.Pts (I) := T.Pts (T.Count);
            T.Count := T.Count - 1;
            Found := True;
            exit;
         end if;
      end loop;
      if not Found and then T.Split then
         Remove (T.Kids (Which (T, P)), P, Found);
      end if;
      if T.Count = 0 and then (for all K of T.Kids => K = null or else Total (K) = 0) then
         if T.Split then
            T.Kids := (others => null);
            T.Split := False;
         end if;
      end if;
   end Remove;

   Root, Other : Tree;
   Seed        : Long_Long_Integer := 12345;
   All_Pts     : array (1 .. 500) of Point;
   Best        : Point;
   Best_D      : Natural;
   Found       : Boolean;
   Ref         : Natural;
begin
   Root := Quad'(X0 => 0, Y0 => 0, Size => 1024, others => <>);
   for I in All_Pts'Range loop
      Seed := (Seed * 69069 + 1) mod 2**20;
      All_Pts (I) := (Integer (Seed mod 1024), Integer ((Seed / 1024 * 37) mod 1024));
      Insert (Root, All_Pts (I));
   end loop;
   Put_Line ("total" & Total (Root)'Image);

   Ref := 0;
   for P of All_Pts loop
      if P.X in 100 .. 400 and then P.Y in 200 .. 700 then
         Ref := Ref + 1;
      end if;
   end loop;
   Put_Line ("range count" & Count_In (Root, 100, 200, 400, 700)'Image
             & " brute" & Ref'Image);

   Best := (0, 0);
   Best_D := Natural'Last;
   Nearest (Root, (512, 512), Best, Best_D);
   Ref := Natural'Last;
   for P of All_Pts loop
      Ref := Natural'Min (Ref, Dist2 (P, (512, 512)));
   end loop;
   Put_Line ("nearest d2" & Best_D'Image & " brute" & Ref'Image);

   for I in 1 .. 250 loop
      Found := False;
      Remove (Root, All_Pts (I * 2), Found);
   end loop;
   Put_Line ("after removal total" & Total (Root)'Image);

   --  Move the north-west quadrant into a second tree
   Other := Root.Kids (1);
   Root.Kids (1) := null;
   Put_Line ("moved" & Total (Other)'Image & " points, root keeps"
             & Total (Root)'Image & ", sum" & Natural'(Total (Other) + Total (Root))'Image);
   Insert (Other, (1, 1));
   Insert (Root, (1, 1));
   Put_Line ("after reinsert: other" & Total (Other)'Image & " root" & Total (Root)'Image
             & " nw kid present " & Boolean'Image (Root.Kids (1) /= null));
   Root.Kids (2) := Root.Kids (3);
   Put_Line ("duplicated quadrant total" & Total (Root)'Image);
   Root := null;
   Other := null;
end Opt_Corpus2_D42_Quadtree;

--  TEST: run -gnatX0 -gnatwJ
--  VALGRIND
--  OUTPUT: total 500
--  OUTPUT: range count 64 brute 64
--  OUTPUT: nearest d2 9 brute 9
--  OUTPUT: after removal total 250
--  OUTPUT: moved 71 points, root keeps 179, sum 250
--  OUTPUT: after reinsert: other 72 root 180 nw kid present TRUE
--  OUTPUT: duplicated quadrant total 184

--  TEST: run -gnatX0 -O2 -gnatwJ
--  VALGRIND
--  OUTPUT: total 500
--  OUTPUT: range count 64 brute 64
--  OUTPUT: nearest d2 9 brute 9
--  OUTPUT: after removal total 250
--  OUTPUT: moved 71 points, root keeps 179, sum 250
--  OUTPUT: after reinsert: other 72 root 180 nw kid present TRUE
--  OUTPUT: duplicated quadrant total 184

--  TEST: run -gnatX0 -gnatp -gnatwJ
--  OUTPUT: total 500
--  OUTPUT: range count 64 brute 64
--  OUTPUT: nearest d2 9 brute 9
--  OUTPUT: after removal total 250
--  OUTPUT: moved 71 points, root keeps 179, sum 250
--  OUTPUT: after reinsert: other 72 root 180 nw kid present TRUE
--  OUTPUT: duplicated quadrant total 184

--  TEST: run -gnatX0 -gnatp -O2 -gnatwJ
--  OUTPUT: total 500
--  OUTPUT: range count 64 brute 64
--  OUTPUT: nearest d2 9 brute 9
--  OUTPUT: after removal total 250
--  OUTPUT: moved 71 points, root keeps 179, sum 250
--  OUTPUT: after reinsert: other 72 root 180 nw kid present TRUE
--  OUTPUT: duplicated quadrant total 184
