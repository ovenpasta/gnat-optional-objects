--  Corpus 2 (tools/review7/c/src/d02_llrb.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Left-leaning red-black tree (Sedgewick): insert and delete-min/delete
--  written in the classic recursive style with an in out root and
--  rotations that work on the in out formal itself (X := rotated copy),
--  colour flips that write components of children, and checks of the
--  red-black invariants (black height, no right-leaning red link).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D02_Llrb is

   type Color is (Red, Black);

   type Node is record
      Key   : Integer;
      Val   : Integer;
      C     : Color := Red;
      Left  : null or Node;
      Right : null or Node;
   end record;

   subtype Tree is null or Node;

   function Is_Red (T : Tree) return Boolean is (T /= null and then T.C = Red);

   procedure Rotate_Left (H : in out Tree) is
      X : Tree := H.Right;
   begin
      H.Right := X.Left;
      X.C := H.C;
      H.C := Red;
      X.Left := H;
      H := X;
   end Rotate_Left;

   procedure Rotate_Right (H : in out Tree) is
      X : Tree := H.Left;
   begin
      H.Left := X.Right;
      X.C := H.C;
      H.C := Red;
      X.Right := H;
      H := X;
   end Rotate_Right;

   procedure Flip (H : in out Node) is
      function Inv (C : Color) return Color is
        (case C is when Red => Black, when Black => Red);
   begin
      H.C := Inv (H.C);
      H.Left.C := Inv (H.Left.C);
      H.Right.C := Inv (H.Right.C);
   end Flip;

   procedure Fix_Up (H : in out Tree) is
   begin
      if Is_Red (H.Right) and then not Is_Red (H.Left) then
         Rotate_Left (H);
      end if;
      if Is_Red (H.Left) and then Is_Red (H.Left.Left) then
         Rotate_Right (H);
      end if;
      if Is_Red (H.Left) and then Is_Red (H.Right) then
         Flip (H);
      end if;
   end Fix_Up;

   procedure Put (H : in out Tree; K, V : Integer) is
   begin
      if H = null then
         H := Node'(Key => K, Val => V, others => <>);
         return;
      end if;
      if K < H.Key then
         Put (H.Left, K, V);
      elsif K > H.Key then
         Put (H.Right, K, V);
      else
         H.Val := V;
      end if;
      Fix_Up (H);
   end Put;

   procedure Insert (Root : in out Tree; K, V : Integer) is
   begin
      Put (Root, K, V);
      Root.C := Black;
   end Insert;

   procedure Move_Red_Left (H : in out Tree) is
   begin
      Flip (H);
      if Is_Red (H.Right.Left) then
         Rotate_Right (H.Right);
         Rotate_Left (H);
         Flip (H);
      end if;
   end Move_Red_Left;

   procedure Move_Red_Right (H : in out Tree) is
   begin
      Flip (H);
      if Is_Red (H.Left.Left) then
         Rotate_Right (H);
         Flip (H);
      end if;
   end Move_Red_Right;

   procedure Delete_Min (H : in out Tree) is
   begin
      if H.Left = null then
         H := null;
         return;
      end if;
      if not Is_Red (H.Left) and then not Is_Red (H.Left.Left) then
         Move_Red_Left (H);
      end if;
      Delete_Min (H.Left);
      Fix_Up (H);
   end Delete_Min;

   function Min (H : Tree) return Tree is
     (if H.Left = null then H else Min (H.Left));

   procedure Delete (H : in out Tree; K : Integer) is
   begin
      if K < H.Key then
         if not Is_Red (H.Left) and then not Is_Red (H.Left.Left) then
            Move_Red_Left (H);
         end if;
         Delete (H.Left, K);
      else
         if Is_Red (H.Left) then
            Rotate_Right (H);
         end if;
         if K = H.Key and then H.Right = null then
            H := null;
            return;
         end if;
         if not Is_Red (H.Right) and then not Is_Red (H.Right.Left) then
            Move_Red_Right (H);
         end if;
         if K = H.Key then
            declare
               M : constant Tree := Min (H.Right);
            begin
               H.Key := M.Key;
               H.Val := M.Val;
            end;
            Delete_Min (H.Right);
         else
            Delete (H.Right, K);
         end if;
      end if;
      Fix_Up (H);
   end Delete;

   function Contains (H : Tree; K : Integer) return Boolean is
     (H /= null
      and then (K = H.Key
                or else (if K < H.Key then Contains (H.Left, K)
                         else Contains (H.Right, K))));

   procedure Remove (Root : in out Tree; K : Integer) is
   begin
      if not Contains (Root, K) then
         return;
      end if;
      if not Is_Red (Root.Left) and then not Is_Red (Root.Right) then
         Root.C := Red;
      end if;
      Delete (Root, K);
      if Root /= null then
         Root.C := Black;
      end if;
   end Remove;

   --  -1 if the invariants are broken, else the black height
   function Black_Height (H : Tree) return Integer is
   begin
      if H = null then
         return 0;
      end if;
      if Is_Red (H.Right) or else (Is_Red (H) and then Is_Red (H.Left)) then
         return -1;
      end if;
      declare
         L : constant Integer := Black_Height (H.Left);
         R : constant Integer := Black_Height (H.Right);
      begin
         if L < 0 or else L /= R then
            return -1;
         end if;
         return L + (if H.C = Black then 1 else 0);
      end;
   end Black_Height;

   function Size (H : Tree) return Natural is
     (if H = null then 0 else 1 + Size (H.Left) + Size (H.Right));

   function Sum_Vals (H : Tree) return Integer is
     (if H = null then 0 else H.Val + Sum_Vals (H.Left) + Sum_Vals (H.Right));

   Root : Tree;
   Bad  : Natural := 0;
begin
   for I in 1 .. 255 loop
      Insert (Root, (I * 37) mod 256, I);
      if Black_Height (Root) < 0 then
         Bad := Bad + 1;
      end if;
   end loop;
   Put_Line ("size" & Size (Root)'Image & " bh" & Black_Height (Root)'Image
             & " bad" & Bad'Image & " sum" & Sum_Vals (Root)'Image);
   for I in 1 .. 50 loop
      Insert (Root, I, -I);
   end loop;
   Put_Line ("updated sum" & Sum_Vals (Root)'Image);
   for I in 1 .. 255 loop
      if I mod 3 = 0 then
         Remove (Root, I);
         if Black_Height (Root) < 0 then
            Bad := Bad + 1;
         end if;
      end if;
   end loop;
   Put_Line ("after removes size" & Size (Root)'Image & " bh"
             & Black_Height (Root)'Image & " bad" & Bad'Image
             & " has 9 " & Contains (Root, 9)'Image
             & " has 10 " & Contains (Root, 10)'Image);
   declare
      Snapshot : constant Tree := Root;
   begin
      while Root /= null loop
         Remove (Root, Min (Root).Key);
         if Root /= null and then Black_Height (Root) < 0 then
            Bad := Bad + 1;
         end if;
      end loop;
      Put_Line ("drained, snapshot size" & Size (Snapshot)'Image
                & " bad" & Bad'Image);
      Root := Snapshot;
   end;
   Remove (Root, 1000);
   Put_Line ("restored size" & Size (Root)'Image);
end Opt_Corpus2_D02_Llrb;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: size 255 bh 6 bad 0 sum 32640
--  OUTPUT: updated sum 25318
--  OUTPUT: after removes size 170 bh 6 bad 0 has 9 FALSE has 10 TRUE
--  OUTPUT: drained, snapshot size 170 bad 0
--  OUTPUT: restored size 170

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: size 255 bh 6 bad 0 sum 32640
--  OUTPUT: updated sum 25318
--  OUTPUT: after removes size 170 bh 6 bad 0 has 9 FALSE has 10 TRUE
--  OUTPUT: drained, snapshot size 170 bad 0
--  OUTPUT: restored size 170

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: size 255 bh 6 bad 0 sum 32640
--  OUTPUT: updated sum 25318
--  OUTPUT: after removes size 170 bh 6 bad 0 has 9 FALSE has 10 TRUE
--  OUTPUT: drained, snapshot size 170 bad 0
--  OUTPUT: restored size 170

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: size 255 bh 6 bad 0 sum 32640
--  OUTPUT: updated sum 25318
--  OUTPUT: after removes size 170 bh 6 bad 0 has 9 FALSE has 10 TRUE
--  OUTPUT: drained, snapshot size 170 bad 0
--  OUTPUT: restored size 170
