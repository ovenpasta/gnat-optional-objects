--  Review 8 corpus program (tools/review8/c/src/e06_rope.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Rope text buffer: an optional binary tree whose leaves hold short
--  fixed-size chunks and whose inner nodes hold the length of their left
--  subtree. Operations: build from a string, index, split, concatenate,
--  insert, delete, replace a character in place, compact adjacent small
--  leaves in place, rebalance from the leaf sequence, substring search,
--  and an undo stack of rope snapshots used by a small editing session.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E06_Rope is

   Chunk : constant := 8;

   type Kind is (Leaf, Concat);

   type Rope_Node (K : Kind := Leaf) is record
      Len : Natural := 0;                 --  total length of this subtree
      case K is
         when Leaf =>
            Text : String (1 .. Chunk);
         when Concat =>
            Weight      : Natural;        --  length of the left subtree
            Left, Right : null or Rope_Node;
      end case;
   end record;
   subtype Rope is null or Rope_Node;

   function Length (R : Rope) return Natural is (if R = null then 0 else R.Len);

   function Make_Leaf (S : String) return Rope is
      N : Rope_Node (Leaf);
   begin
      N.Len := S'Length;
      N.Text := (others => '.');
      N.Text (1 .. S'Length) := S;
      return N;
   end Make_Leaf;

   function Cat (A, B : Rope) return Rope is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      end if;
      return Rope_Node'(K => Concat, Len => A.Len + B.Len, Weight => A.Len,
                        Left => A, Right => B);
   end Cat;

   function Build (S : String) return Rope is
   begin
      if S'Length = 0 then
         return null;
      elsif S'Length <= Chunk then
         return Make_Leaf (S);
      end if;
      declare
         Mid : constant Positive := S'First + S'Length / 2;
      begin
         return Cat (Build (S (S'First .. Mid - 1)), Build (S (Mid .. S'Last)));
      end;
   end Build;

   function To_String (R : Rope) return String is
   begin
      if R = null then
         return "";
      elsif R.K = Leaf then
         return R.Text (1 .. R.Len);
      else
         return To_String (R.Left) & To_String (R.Right);
      end if;
   end To_String;

   function Index (R : Rope; I : Positive) return Character is
      Cur : Rope := R;
      J   : Positive := I;
   begin
      loop
         if Cur = null or else J > Cur.Len then
            raise Constraint_Error with "index" & I'Image & " out of range";
         end if;
         exit when Cur.K = Leaf;
         if J <= Cur.Weight then
            Cur := Cur.Left;
         else
            J := J - Cur.Weight;
            Cur := Cur.Right;
         end if;
      end loop;
      return Cur.Text (J);
   end Index;

   procedure Split (R : Rope; At_Pos : Natural; L, Rt : out Rope) is
   begin
      --  L gets the first At_Pos characters, Rt the rest
      if R = null then
         L := null;
         Rt := null;
      elsif At_Pos = 0 then
         L := null;
         Rt := R;
      elsif At_Pos >= R.Len then
         L := R;
         Rt := null;
      elsif R.K = Leaf then
         L := Make_Leaf (R.Text (1 .. At_Pos));
         Rt := Make_Leaf (R.Text (At_Pos + 1 .. R.Len));
      elsif At_Pos <= R.Weight then
         declare
            LL, LR : Rope;
         begin
            Split (R.Left, At_Pos, LL, LR);
            L := LL;
            Rt := Cat (LR, R.Right);
         end;
      else
         declare
            RL, RR : Rope;
         begin
            Split (R.Right, At_Pos - R.Weight, RL, RR);
            L := Cat (R.Left, RL);
            Rt := RR;
         end;
      end if;
   end Split;

   procedure Insert (R : in out Rope; At_Pos : Natural; S : String) is
      A, B : Rope;
   begin
      Split (R, At_Pos, A, B);
      R := Cat (Cat (A, Build (S)), B);
   end Insert;

   procedure Delete (R : in out Rope; From : Positive; Count : Natural) is
      A, B, C, D : Rope;
   begin
      Split (R, From - 1, A, B);
      Split (B, Count, C, D);
      R := Cat (A, D);
   end Delete;

   procedure Set_Char (R : in out Rope; I : Positive; C : Character) is
   begin
      if R.K = Leaf then
         R.Text (I) := C;
      elsif I <= R.Weight then
         Set_Char (R.Left, I, C);
      else
         Set_Char (R.Right, I - R.Weight, C);
      end if;
   end Set_Char;

   function Depth (R : Rope) return Natural is
     (if R = null then 0
      elsif R.K = Leaf then 1
      else 1 + Natural'Max (Depth (R.Left), Depth (R.Right)));

   function Leaves (R : Rope) return Natural is
     (if R = null then 0
      elsif R.K = Leaf then 1
      else Leaves (R.Left) + Leaves (R.Right));

   Merges : Natural := 0;

   procedure Compact (R : in out Rope) is
   begin
      if R = null or else R.K = Leaf then
         return;
      end if;
      Compact (R.Left);
      Compact (R.Right);
      if R.Left.K = Leaf and then R.Right.K = Leaf
        and then R.Len <= Chunk
      then
         R := Make_Leaf (R.Left.Text (1 .. R.Left.Len)
                         & R.Right.Text (1 .. R.Right.Len));
         Merges := Merges + 1;
      end if;
   end Compact;

   function Rebalance (R : Rope) return Rope is
      Max_Leaves : constant Natural := Leaves (R);
      type Leaf_Array is array (1 .. Max_Leaves) of Rope;
      All_Leaves : Leaf_Array;
      N : Natural := 0;

      procedure Collect (T : Rope) is
      begin
         if T /= null then
            if T.K = Leaf then
               N := N + 1;
               All_Leaves (N) := T;
            else
               Collect (T.Left);
               Collect (T.Right);
            end if;
         end if;
      end Collect;

      function Join (Lo, Hi : Positive) return Rope is
      begin
         if Lo = Hi then
            return All_Leaves (Lo);
         end if;
         declare
            Mid : constant Positive := (Lo + Hi) / 2;
         begin
            return Cat (Join (Lo, Mid), Join (Mid + 1, Hi));
         end;
      end Join;
   begin
      if R = null then
         return null;
      end if;
      Collect (R);
      return Join (1, N);
   end Rebalance;

   function Find (R : Rope; Pattern : String) return Natural is
      L : constant Natural := Length (R);
   begin
      for Start in 1 .. L - Pattern'Length + 1 loop
         declare
            Ok : Boolean := True;
         begin
            for J in Pattern'Range loop
               if Index (R, Start + J - Pattern'First) /= Pattern (J) then
                  Ok := False;
                  exit;
               end if;
            end loop;
            if Ok then
               return Start;
            end if;
         end;
      end loop;
      return 0;
   end Find;

   procedure Show (Title : String; R : Rope) is
   begin
      Put_Line (Title & ": """ & To_String (R) & """ len" & Length (R)'Image
                & " depth" & Depth (R)'Image & " leaves" & Leaves (R)'Image);
   end Show;

   ---------------------
   -- Editing session --
   ---------------------

   Max_Undo : constant := 10;
   type Undo_Stack is array (1 .. Max_Undo) of Rope;

   Buffer : Rope;
   Undo   : Undo_Stack;
   N_Undo : Natural := 0;

   procedure Save is
   begin
      if N_Undo = Max_Undo then
         for I in 1 .. Max_Undo - 1 loop
            Undo (I) := Undo (I + 1);
         end loop;
         N_Undo := N_Undo - 1;
      end if;
      N_Undo := N_Undo + 1;
      Undo (N_Undo) := Buffer;
   end Save;

   procedure Undo_Last is
   begin
      if N_Undo = 0 then
         Put_Line ("nothing to undo");
         return;
      end if;
      Buffer := Undo (N_Undo);
      Undo (N_Undo) := null;
      N_Undo := N_Undo - 1;
   end Undo_Last;

   procedure Replace_All (R : in out Rope; From, To : String) is
      P : Natural := Find (R, From);
      Count : Natural := 0;
   begin
      while P /= 0 loop
         Delete (R, P, From'Length);
         Insert (R, P - 1, To);
         Count := Count + 1;
         P := Find (R, From);
      end loop;
      Put_Line ("replaced" & Count'Image & " occurrence(s) of " & From);
   end Replace_All;

   procedure Upcase_Words (R : in out Rope) is
      Prev : Character := ' ';
   begin
      for I in 1 .. Length (R) loop
         declare
            C : constant Character := Index (R, I);
         begin
            if Prev = ' ' and then C in 'a' .. 'z' then
               Set_Char (R, I, Character'Val (Character'Pos (C) - 32));
            end if;
            Prev := C;
         end;
      end loop;
   end Upcase_Words;

   Left_Part, Right_Part : Rope;
begin
   Buffer := Build ("the quick brown fox jumps over the lazy dog");
   Show ("initial", Buffer);
   Put_Line ("char 5 = " & Index (Buffer, 5) & ", char 41 = "
             & Index (Buffer, 41));

   Split (Buffer, 19, Left_Part, Right_Part);
   Show ("left", Left_Part);
   Show ("right", Right_Part);
   Show ("rejoined", Cat (Right_Part, Left_Part));

   Save;
   Insert (Buffer, 10, "red ");
   Show ("insert", Buffer);
   Save;
   Delete (Buffer, 5, 6);
   Show ("delete", Buffer);
   Save;
   Insert (Buffer, 0, ">> ");
   Insert (Buffer, Length (Buffer), " <<");
   Show ("ends", Buffer);
   Save;
   Replace_All (Buffer, "the", "a");
   Show ("replace", Buffer);
   Save;
   Upcase_Words (Buffer);
   Show ("upcase", Buffer);

   for I in 1 .. 12 loop
      Insert (Buffer, Length (Buffer) / 2, Character'Val (Character'Pos ('a') + I - 1) & "");
   end loop;
   Show ("many inserts", Buffer);
   Merges := 0;
   Compact (Buffer);
   Show ("compacted (" & Merges'Image & " merges)", Buffer);
   Buffer := Rebalance (Buffer);
   Show ("rebalanced", Buffer);
   Put_Line ("find 'Lazy' at" & Find (Buffer, "Lazy")'Image
             & ", find 'cat' at" & Find (Buffer, "cat")'Image);

   begin
      Put_Line ("char 500 = " & Index (Buffer, 500));
   exception
      when Constraint_Error =>
         Put_Line ("index 500 rejected");
   end;

   while N_Undo > 0 loop
      Undo_Last;
      Show ("undo", Buffer);
   end loop;
   Undo_Last;

   declare
      Copy : Rope := Buffer;
   begin
      Set_Char (Copy, 1, 'T');
      Put_Line ("copy: " & To_String (Copy));
      Put_Line ("orig: " & To_String (Buffer));
      Put_Line ("equal: " & Boolean'Image (Copy = Buffer));
      Set_Char (Copy, 1, 't');
      Put_Line ("equal again: " & Boolean'Image (Copy = Buffer));
   end;
   Buffer := null;
   Show ("cleared", Buffer);
end Opt_Corpus3_E06_Rope;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: initial: "the quick brown fox jumps over the lazy dog" len 43 depth 4 leaves 8
--  OUTPUT: char 5 = q, char 41 = d
--  OUTPUT: left: "the quick brown fox" len 19 depth 3 leaves 4
--  OUTPUT: right: " jumps over the lazy dog" len 24 depth 4 leaves 5
--  OUTPUT: rejoined: " jumps over the lazy dogthe quick brown fox" len 43 depth 5 leaves 9
--  OUTPUT: insert: "the quick red brown fox jumps over the lazy dog" len 47 depth 5 leaves 9
--  OUTPUT: delete: "the red brown fox jumps over the lazy dog" len 41 depth 6 leaves 8
--  OUTPUT: ends: ">> the red brown fox jumps over the lazy dog <<" len 47 depth 8 leaves 10
--  OUTPUT: replaced 2 occurrence(s) of the
--  OUTPUT: replace: ">> a red brown fox jumps over a lazy dog <<" len 43 depth 8 leaves 12
--  OUTPUT: upcase: ">> A Red Brown Fox Jumps Over A Lazy Dog <<" len 43 depth 8 leaves 12
--  OUTPUT: many inserts: ">> A Red Brown Fox Juacegikljhfdbmps Over A Lazy Dog <<" len 55 depth 14 leaves 25
--  OUTPUT: compacted ( 1 merges): ">> A Red Brown Fox Juacegikljhfdbmps Over A Lazy Dog <<" len 55 depth 14 leaves 24
--  OUTPUT: rebalanced: ">> A Red Brown Fox Juacegikljhfdbmps Over A Lazy Dog <<" len 55 depth 6 leaves 24
--  OUTPUT: find 'Lazy' at 45, find 'cat' at 0
--  OUTPUT: index 500 rejected
--  OUTPUT: undo: ">> a red brown fox jumps over a lazy dog <<" len 43 depth 8 leaves 12
--  OUTPUT: undo: ">> the red brown fox jumps over the lazy dog <<" len 47 depth 8 leaves 10
--  OUTPUT: undo: "the red brown fox jumps over the lazy dog" len 41 depth 6 leaves 8
--  OUTPUT: undo: "the quick red brown fox jumps over the lazy dog" len 47 depth 5 leaves 9
--  OUTPUT: undo: "the quick brown fox jumps over the lazy dog" len 43 depth 4 leaves 8
--  OUTPUT: nothing to undo
--  OUTPUT: copy: The quick brown fox jumps over the lazy dog
--  OUTPUT: orig: the quick brown fox jumps over the lazy dog
--  OUTPUT: equal: FALSE
--  OUTPUT: equal again: TRUE
--  OUTPUT: cleared: "" len 0 depth 0 leaves 0

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: initial: "the quick brown fox jumps over the lazy dog" len 43 depth 4 leaves 8
--  OUTPUT: char 5 = q, char 41 = d
--  OUTPUT: left: "the quick brown fox" len 19 depth 3 leaves 4
--  OUTPUT: right: " jumps over the lazy dog" len 24 depth 4 leaves 5
--  OUTPUT: rejoined: " jumps over the lazy dogthe quick brown fox" len 43 depth 5 leaves 9
--  OUTPUT: insert: "the quick red brown fox jumps over the lazy dog" len 47 depth 5 leaves 9
--  OUTPUT: delete: "the red brown fox jumps over the lazy dog" len 41 depth 6 leaves 8
--  OUTPUT: ends: ">> the red brown fox jumps over the lazy dog <<" len 47 depth 8 leaves 10
--  OUTPUT: replaced 2 occurrence(s) of the
--  OUTPUT: replace: ">> a red brown fox jumps over a lazy dog <<" len 43 depth 8 leaves 12
--  OUTPUT: upcase: ">> A Red Brown Fox Jumps Over A Lazy Dog <<" len 43 depth 8 leaves 12
--  OUTPUT: many inserts: ">> A Red Brown Fox Juacegikljhfdbmps Over A Lazy Dog <<" len 55 depth 14 leaves 25
--  OUTPUT: compacted ( 1 merges): ">> A Red Brown Fox Juacegikljhfdbmps Over A Lazy Dog <<" len 55 depth 14 leaves 24
--  OUTPUT: rebalanced: ">> A Red Brown Fox Juacegikljhfdbmps Over A Lazy Dog <<" len 55 depth 6 leaves 24
--  OUTPUT: find 'Lazy' at 45, find 'cat' at 0
--  OUTPUT: index 500 rejected
--  OUTPUT: undo: ">> a red brown fox jumps over a lazy dog <<" len 43 depth 8 leaves 12
--  OUTPUT: undo: ">> the red brown fox jumps over the lazy dog <<" len 47 depth 8 leaves 10
--  OUTPUT: undo: "the red brown fox jumps over the lazy dog" len 41 depth 6 leaves 8
--  OUTPUT: undo: "the quick red brown fox jumps over the lazy dog" len 47 depth 5 leaves 9
--  OUTPUT: undo: "the quick brown fox jumps over the lazy dog" len 43 depth 4 leaves 8
--  OUTPUT: nothing to undo
--  OUTPUT: copy: The quick brown fox jumps over the lazy dog
--  OUTPUT: orig: the quick brown fox jumps over the lazy dog
--  OUTPUT: equal: FALSE
--  OUTPUT: equal again: TRUE
--  OUTPUT: cleared: "" len 0 depth 0 leaves 0
