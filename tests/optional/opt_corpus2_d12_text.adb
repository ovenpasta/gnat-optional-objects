--  Corpus 2 (tools/review7/c/src/d12_text.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Text utilities: tokenizing a paragraph into an optional list of word
--  records (fixed-size buffer + length, optional "annotation" part for
--  capitalised words), word frequency counting in a BST keyed by the
--  lower-cased word, top-k extraction, greedy line filling with full
--  justification, and a concordance (word -> optional list of line numbers).

with Ada.Text_IO;             use Ada.Text_IO;
with Ada.Characters.Handling; use Ada.Characters.Handling;

procedure Opt_Corpus2_D12_Text is

   Max_Word : constant := 16;

   type Annotation is record
      Original : String (1 .. Max_Word);
      Position : Positive;
   end record;

   type Word is record
      Text : String (1 .. Max_Word) := (others => ' ');
      Len  : Natural := 0;
      Note : null or Annotation;   --  present when the word was capitalised
      Next : null or Word;
   end record;
   subtype Words is null or Word;

   type Line_Ref is record
      Line : Positive;
      Next : null or Line_Ref;
   end record;

   type Entry_Node is record
      Key   : String (1 .. Max_Word);
      Len   : Natural;
      Count : Natural := 1;
      Lines : null or Line_Ref;
      Left, Right : null or Entry_Node;
   end record;
   subtype Index is null or Entry_Node;

   Text : constant String :=
     "The quick brown fox jumps over the lazy dog. The dog sleeps; the fox "
     & "runs. A quick end to a lazy day is what the old dog wanted, but the "
     & "fox had other plans for the evening and the quick brown dog.";

   function Tokenize (S : String) return Words is
      Head : Words;
      I    : Positive := S'First;
      Pos  : Positive := 1;

      procedure Append (L : in out Words; W : Word) is
      begin
         if L = null then
            L := W;
         else
            Append (L.Next, W);
         end if;
      end Append;
   begin
      while I <= S'Last loop
         if Is_Letter (S (I)) then
            declare
               J : Positive := I;
               W : Word;
            begin
               while J <= S'Last and then Is_Letter (S (J)) loop
                  J := J + 1;
               end loop;
               W.Len := J - I;
               W.Text (1 .. W.Len) := To_Lower (S (I .. J - 1));
               if Is_Upper (S (I)) then
                  W.Note := Annotation'(Original => W.Text, Position => Pos);
                  W.Note.Original (1 .. W.Len) := S (I .. J - 1);
               end if;
               Append (Head, W);
               Pos := Pos + 1;
               I := J;
            end;
         else
            I := I + 1;
         end if;
      end loop;
      return Head;
   end Tokenize;

   function Key_Of (W : Word) return String is (W.Text (1 .. W.Len));

   procedure Add_Line (L : in out null or Line_Ref; Line : Positive) is
   begin
      if L = null then
         L := Line_Ref'(Line, null);
      elsif L.Line /= Line then
         Add_Line (L.Next, Line);
      end if;
   end Add_Line;

   procedure Count_Word (T : in out Index; K : String; Line : Positive) is
   begin
      if T = null then
         T := Entry_Node'(Key => (others => ' '), Len => K'Length, others => <>);
         T.Key (1 .. K'Length) := K;
         Add_Line (T.Lines, Line);
      elsif K < T.Key (1 .. T.Len) then
         Count_Word (T.Left, K, Line);
      elsif K > T.Key (1 .. T.Len) then
         Count_Word (T.Right, K, Line);
      else
         T.Count := T.Count + 1;
         Add_Line (T.Lines, Line);
      end if;
   end Count_Word;

   function Distinct (T : Index) return Natural is
     (if T = null then 0 else 1 + Distinct (T.Left) + Distinct (T.Right));

   function Max_Count (T : Index) return Natural is
     (if T = null then 0
      else Natural'Max (T.Count, Natural'Max (Max_Count (T.Left), Max_Count (T.Right))));

   procedure Print_With_Count (T : Index; C : Natural) is
   begin
      if T /= null then
         Print_With_Count (T.Left, C);
         if T.Count = C then
            Put (" " & T.Key (1 .. T.Len));
         end if;
         Print_With_Count (T.Right, C);
      end if;
   end Print_With_Count;

   function Lines_Image (L : null or Line_Ref) return String is
     (if L = null then "" else L.Line'Image & Lines_Image (L.Next));

   function Find (T : Index; K : String) return Index is
     (if T = null then null
      elsif K < T.Key (1 .. T.Len) then Find (T.Left, K)
      elsif K > T.Key (1 .. T.Len) then Find (T.Right, K)
      else T);

   --  greedy fill of width W, full justification except last line
   procedure Justify (L : Words; Width : Positive; Idx : in out Index) is
      Cur   : Words := L;
      Line  : Positive := 1;
   begin
      while Cur /= null loop
         declare
            First  : constant Words := Cur;
            Count  : Natural := 0;
            Chars  : Natural := 0;
            Probe  : Words := Cur;
         begin
            while Probe /= null
              and then Chars + Probe.Len + Count <= Width
            loop
               Chars := Chars + Probe.Len;
               Count := Count + 1;
               Probe := Probe.Next;
            end loop;
            declare
               Gaps  : constant Natural := Count - 1;
               Spare : constant Natural := Width - Chars;
               Buf   : String (1 .. Width) := (others => ' ');
               P     : Positive := 1;
               W     : Words := First;
            begin
               for K in 1 .. Count loop
                  Buf (P .. P + W.Len - 1) :=
                    (if W.Note /= null then W.Note.Original (1 .. W.Len)
                     else W.Text (1 .. W.Len));
                  Count_Word (Idx, Key_Of (W), Line);
                  P := P + W.Len;
                  if K < Count then
                     P := P + (if Probe = null then 1
                               else Spare / Gaps + (if K <= Spare mod Gaps then 1 else 0));
                  end if;
                  W := W.Next;
               end loop;
               Put_Line ("|" & Buf & "|");
            end;
            Cur := Probe;
            Line := Line + 1;
         end;
      end loop;
   end Justify;

   type Probe_Array is array (1 .. 4) of String (1 .. 8);
   Probe_Words : constant Probe_Array :=
     ["fox     ", "dog     ", "lazy    ", "zebra   "];
   All_Words : Words;
   Idx       : Index;
   Caps      : Natural := 0;
   W         : Words;
begin
   All_Words := Tokenize (Text);
   W := All_Words;
   while W /= null loop
      if W.Note /= null then
         Caps := Caps + 1;
         Put (" " & W.Note.Original (1 .. W.Len) & "@" & W.Note.Position'Image);
      end if;
      W := W.Next;
   end loop;
   New_Line;
   Put_Line ("capitalised" & Caps'Image);
   Justify (All_Words, 36, Idx);
   Put_Line ("distinct" & Distinct (Idx)'Image & " max" & Max_Count (Idx)'Image);
   for C in reverse 3 .. Max_Count (Idx) loop
      Put ("count" & C'Image & ":");
      Print_With_Count (Idx, C);
      New_Line;
   end loop;
   for K of Probe_Words loop
      declare
         E : constant Index := Find (Idx, K (1 .. (if K (4) = ' ' then 3 else 4)));
         S : constant String := (if E = null then " none" else Lines_Image (E.Lines));
      begin
         Put_Line (K & " on lines" & S);
      end;
   end loop;
   --  drop the first sentence (9 words) and capitalise the new head
   for I in 1 .. 9 loop
      All_Words := All_Words.Next;
   end loop;
   All_Words.Note := Annotation'(Original => (others => ' '), Position => 1);
   All_Words.Note.Original (1 .. All_Words.Len) :=
     To_Upper (All_Words.Text (1 .. 1)) & All_Words.Text (2 .. All_Words.Len);
   Idx := null;
   Justify (All_Words, 28, Idx);
   Put_Line ("distinct" & Distinct (Idx)'Image);
end Opt_Corpus2_D12_Text;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  The@ 1 The@ 10 A@ 16
--  OUTPUT: capitalised 3
--  OUTPUT: |The  quick  brown fox jumps over the|
--  OUTPUT: |lazy dog The dog sleeps the fox runs|
--  OUTPUT: |A  quick  end  to a lazy day is what|
--  OUTPUT: |the  old  dog wanted but the fox had|
--  OUTPUT: |other  plans for the evening and the|
--  OUTPUT: |quick brown dog                     |
--  OUTPUT: distinct 25 max 8
--  OUTPUT: count 8: the
--  OUTPUT: count 7:
--  OUTPUT: count 6:
--  OUTPUT: count 5:
--  OUTPUT: count 4: dog
--  OUTPUT: count 3: fox quick
--  OUTPUT: fox      on lines 1 2 4
--  OUTPUT: dog      on lines 2 4 6
--  OUTPUT: lazy     on lines 2 3
--  OUTPUT: zebra    on lines none
--  OUTPUT: |The  dog sleeps the fox runs|
--  OUTPUT: |A quick end to a lazy day is|
--  OUTPUT: |what  the old dog wanted but|
--  OUTPUT: |the  fox had other plans for|
--  OUTPUT: |the  evening  and  the quick|
--  OUTPUT: |brown dog                   |
--  OUTPUT: distinct 23

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  The@ 1 The@ 10 A@ 16
--  OUTPUT: capitalised 3
--  OUTPUT: |The  quick  brown fox jumps over the|
--  OUTPUT: |lazy dog The dog sleeps the fox runs|
--  OUTPUT: |A  quick  end  to a lazy day is what|
--  OUTPUT: |the  old  dog wanted but the fox had|
--  OUTPUT: |other  plans for the evening and the|
--  OUTPUT: |quick brown dog                     |
--  OUTPUT: distinct 25 max 8
--  OUTPUT: count 8: the
--  OUTPUT: count 7:
--  OUTPUT: count 6:
--  OUTPUT: count 5:
--  OUTPUT: count 4: dog
--  OUTPUT: count 3: fox quick
--  OUTPUT: fox      on lines 1 2 4
--  OUTPUT: dog      on lines 2 4 6
--  OUTPUT: lazy     on lines 2 3
--  OUTPUT: zebra    on lines none
--  OUTPUT: |The  dog sleeps the fox runs|
--  OUTPUT: |A quick end to a lazy day is|
--  OUTPUT: |what  the old dog wanted but|
--  OUTPUT: |the  fox had other plans for|
--  OUTPUT: |the  evening  and  the quick|
--  OUTPUT: |brown dog                   |
--  OUTPUT: distinct 23

--  TEST: run -gnatX0 -gnatp
--  OUTPUT:  The@ 1 The@ 10 A@ 16
--  OUTPUT: capitalised 3
--  OUTPUT: |The  quick  brown fox jumps over the|
--  OUTPUT: |lazy dog The dog sleeps the fox runs|
--  OUTPUT: |A  quick  end  to a lazy day is what|
--  OUTPUT: |the  old  dog wanted but the fox had|
--  OUTPUT: |other  plans for the evening and the|
--  OUTPUT: |quick brown dog                     |
--  OUTPUT: distinct 25 max 8
--  OUTPUT: count 8: the
--  OUTPUT: count 7:
--  OUTPUT: count 6:
--  OUTPUT: count 5:
--  OUTPUT: count 4: dog
--  OUTPUT: count 3: fox quick
--  OUTPUT: fox      on lines 1 2 4
--  OUTPUT: dog      on lines 2 4 6
--  OUTPUT: lazy     on lines 2 3
--  OUTPUT: zebra    on lines none
--  OUTPUT: |The  dog sleeps the fox runs|
--  OUTPUT: |A quick end to a lazy day is|
--  OUTPUT: |what  the old dog wanted but|
--  OUTPUT: |the  fox had other plans for|
--  OUTPUT: |the  evening  and  the quick|
--  OUTPUT: |brown dog                   |
--  OUTPUT: distinct 23

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT:  The@ 1 The@ 10 A@ 16
--  OUTPUT: capitalised 3
--  OUTPUT: |The  quick  brown fox jumps over the|
--  OUTPUT: |lazy dog The dog sleeps the fox runs|
--  OUTPUT: |A  quick  end  to a lazy day is what|
--  OUTPUT: |the  old  dog wanted but the fox had|
--  OUTPUT: |other  plans for the evening and the|
--  OUTPUT: |quick brown dog                     |
--  OUTPUT: distinct 25 max 8
--  OUTPUT: count 8: the
--  OUTPUT: count 7:
--  OUTPUT: count 6:
--  OUTPUT: count 5:
--  OUTPUT: count 4: dog
--  OUTPUT: count 3: fox quick
--  OUTPUT: fox      on lines 1 2 4
--  OUTPUT: dog      on lines 2 4 6
--  OUTPUT: lazy     on lines 2 3
--  OUTPUT: zebra    on lines none
--  OUTPUT: |The  dog sleeps the fox runs|
--  OUTPUT: |A quick end to a lazy day is|
--  OUTPUT: |what  the old dog wanted but|
--  OUTPUT: |the  fox had other plans for|
--  OUTPUT: |the  evening  and  the quick|
--  OUTPUT: |brown dog                   |
--  OUTPUT: distinct 23
