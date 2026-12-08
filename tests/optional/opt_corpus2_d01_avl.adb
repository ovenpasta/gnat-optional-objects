--  Corpus 2 (tools/review7/c/src/d01_avl.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  AVL tree with heights stored in nodes; rotations written as functions
--  returning the new subtree root (X.Left := Rotate_Left (X.Left)),
--  insert/delete as in out procedures, verification of the AVL invariant,
--  range queries and an in-order fold into an array.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D01_Avl is

   type Node is record
      Key    : Integer;
      Height : Positive := 1;
      Left   : null or Node;
      Right  : null or Node;
   end record;

   subtype Tree is null or Node;

   function H (T : Tree) return Natural is (if T = null then 0 else T.Height);

   procedure Fix_Height (T : in out Node) is
   begin
      T.Height := 1 + Natural'Max (H (T.Left), H (T.Right));
   end Fix_Height;

   function Balance_Factor (T : Tree) return Integer is
     (if T = null then 0 else H (T.Left) - H (T.Right));

   function Rotate_Right (T : Tree) return Tree is
      L : Tree := T.Left;
      R : Tree := T;
   begin
      R.Left := L.Right;
      Fix_Height (R);
      L.Right := R;
      Fix_Height (L);
      return L;
   end Rotate_Right;

   function Rotate_Left (T : Tree) return Tree is
      R : Tree := T.Right;
      L : Tree := T;
   begin
      L.Right := R.Left;
      Fix_Height (L);
      R.Left := L;
      Fix_Height (R);
      return R;
   end Rotate_Left;

   function Rebalance (T : Tree) return Tree is
      X : Tree := T;
   begin
      Fix_Height (X);
      if Balance_Factor (X) > 1 then
         if Balance_Factor (X.Left) < 0 then
            X.Left := Rotate_Left (X.Left);
         end if;
         return Rotate_Right (X);
      elsif Balance_Factor (X) < -1 then
         if Balance_Factor (X.Right) > 0 then
            X.Right := Rotate_Right (X.Right);
         end if;
         return Rotate_Left (X);
      end if;
      return X;
   end Rebalance;

   procedure Insert (T : in out Tree; K : Integer) is
   begin
      if T = null then
         T := Node'(Key => K, others => <>);
         return;
      elsif K < T.Key then
         Insert (T.Left, K);
      elsif K > T.Key then
         Insert (T.Right, K);
      else
         return;
      end if;
      T := Rebalance (T);
   end Insert;

   function Min_Key (T : Tree) return Integer is
     (if T.Left = null then T.Key else Min_Key (T.Left));

   procedure Delete (T : in out Tree; K : Integer) is
   begin
      if T = null then
         return;
      elsif K < T.Key then
         Delete (T.Left, K);
      elsif K > T.Key then
         Delete (T.Right, K);
      elsif T.Left = null or else T.Right = null then
         T := (if T.Left /= null then T.Left else T.Right);
         return;
      else
         T.Key := Min_Key (T.Right);
         Delete (T.Right, T.Key);
      end if;
      T := Rebalance (T);
   end Delete;

   function Is_Avl (T : Tree) return Boolean is
     (T = null
      or else (abs Balance_Factor (T) <= 1
               and then T.Height = 1 + Natural'Max (H (T.Left), H (T.Right))
               and then (T.Left = null or else T.Left.Key < T.Key)
               and then (T.Right = null or else T.Right.Key > T.Key)
               and then Is_Avl (T.Left) and then Is_Avl (T.Right)));

   function Size (T : Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   function Count_Range (T : Tree; Lo, Hi : Integer) return Natural is
   begin
      if T = null then
         return 0;
      elsif T.Key < Lo then
         return Count_Range (T.Right, Lo, Hi);
      elsif T.Key > Hi then
         return Count_Range (T.Left, Lo, Hi);
      else
         return 1 + Count_Range (T.Left, Lo, Hi) + Count_Range (T.Right, Lo, Hi);
      end if;
   end Count_Range;

   type Int_Array is array (Positive range <>) of Integer;

   procedure Flatten (T : Tree; A : in out Int_Array; Last : in out Natural) is
   begin
      if T /= null then
         Flatten (T.Left, A, Last);
         Last := Last + 1;
         A (Last) := T.Key;
         Flatten (T.Right, A, Last);
      end if;
   end Flatten;

   Root, Copy : Tree;
   Seed : Natural := 17;
   function Next_Rand return Natural is
   begin
      Seed := (Seed * 1103 + 12345) mod 32768;
      return Seed;
   end Next_Rand;
begin
   for I in 1 .. 200 loop
      Insert (Root, I);
      if not Is_Avl (Root) then
         Put_Line ("not AVL after insert" & I'Image);
      end if;
   end loop;
   Put_Line ("ascending: size" & Size (Root)'Image & " height" & H (Root)'Image);

   for I in 1 .. 300 loop
      Insert (Root, Next_Rand mod 1000);
   end loop;
   Put_Line ("random: size" & Size (Root)'Image & " height" & H (Root)'Image
             & " avl " & Is_Avl (Root)'Image);

   Copy := Root;
   for I in 1 .. 150 loop
      Delete (Root, I * 2);
   end loop;
   Put_Line ("after delete: size" & Size (Root)'Image & " avl "
             & Is_Avl (Root)'Image & " copy size" & Size (Copy)'Image);
   Put_Line ("range 100..199:" & Count_Range (Root, 100, 199)'Image
             & " in copy:" & Count_Range (Copy, 100, 199)'Image);

   declare
      A    : Int_Array (1 .. Size (Root));
      Last : Natural := 0;
      Ok   : Boolean;
   begin
      Flatten (Root, A, Last);
      Ok := (for all I in A'First .. Last - 1 => A (I) < A (I + 1));
      Put_Line ("sorted " & Ok'Image & " first" & A (1)'Image
                & " last" & A (Last)'Image);
   end;

   while Root /= null loop
      Delete (Root, Root.Key);
      exit when not Is_Avl (Root);
   end loop;
   Put_Line ("emptied " & Boolean'Image (Root = null));
   Root := Copy.Left;
   Root.Right := Copy.Right;
   Put_Line ("mixed size" & Size (Root)'Image);
   Copy := null;
end Opt_Corpus2_D01_Avl;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: ascending: size 200 height 8
--  OUTPUT: random: size 338 height 10 avl TRUE
--  OUTPUT: after delete: size 230 avl TRUE copy size 338
--  OUTPUT: range 100..199: 50 in copy: 100
--  OUTPUT: sorted TRUE first 0 last 993
--  OUTPUT: emptied TRUE
--  OUTPUT: mixed size 274

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: ascending: size 200 height 8
--  OUTPUT: random: size 338 height 10 avl TRUE
--  OUTPUT: after delete: size 230 avl TRUE copy size 338
--  OUTPUT: range 100..199: 50 in copy: 100
--  OUTPUT: sorted TRUE first 0 last 993
--  OUTPUT: emptied TRUE
--  OUTPUT: mixed size 274

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: ascending: size 200 height 8
--  OUTPUT: random: size 338 height 10 avl TRUE
--  OUTPUT: after delete: size 230 avl TRUE copy size 338
--  OUTPUT: range 100..199: 50 in copy: 100
--  OUTPUT: sorted TRUE first 0 last 993
--  OUTPUT: emptied TRUE
--  OUTPUT: mixed size 274

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: ascending: size 200 height 8
--  OUTPUT: random: size 338 height 10 avl TRUE
--  OUTPUT: after delete: size 230 avl TRUE copy size 338
--  OUTPUT: range 100..199: 50 in copy: 100
--  OUTPUT: sorted TRUE first 0 last 993
--  OUTPUT: emptied TRUE
--  OUTPUT: mixed size 274
