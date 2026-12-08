--  Non-interference corpus (review6/corpus/src/c06_text.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Text processing: a document is a list of lines, each line an optional
--  wrapped string plus an optional list of words. Word splitting, upper
--  casing in place (by-reference String actuals of optional parts),
--  search and replace that builds a new line value, joining lines.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Characters.Handling; use Ada.Characters.Handling;

procedure Opt_Corpus_C06_Text is

   type Text (Len : Natural) is record
      S : String (1 .. Len);
   end record;

   type Word_Cell is record
      W    : null or Text;
      Next : null or Word_Cell;
   end record;

   type Line is record
      Number : Positive;
      Body_T : null or Text;
      Words  : null or Word_Cell;
      Next   : null or Line;
   end record;

   subtype Doc is null or Line;

   function Mk (S : String) return Text is (Text'(S'Length, S));

   procedure Upper (S : in out String) is
   begin
      for C of S loop
         C := To_Upper (C);
      end loop;
   end Upper;

   procedure Split (L : in out Line) is
      procedure Add (WL : in out null or Word_Cell; S : String) is
      begin
         if WL = null then
            WL := Word_Cell'(W => Mk (S), Next => null);
         else
            Add (WL.Next, S);
         end if;
      end Add;
      First : Natural := 0;
   begin
      L.Words := null;
      if L.Body_T = null then
         return;
      end if;
      for I in L.Body_T.S'Range loop
         if L.Body_T.S (I) /= ' ' and then First = 0 then
            First := I;
         end if;
         if First /= 0
           and then (I = L.Body_T.S'Last or else L.Body_T.S (I + 1) = ' ')
         then
            Add (L.Words, L.Body_T.S (First .. I));
            First := 0;
         end if;
      end loop;
   end Split;

   function Count_Words (WL : null or Word_Cell) return Natural is
     (if WL = null then 0 else 1 + Count_Words (WL.Next));

   function Replace (S, From, To : String) return String is
   begin
      for I in S'First .. S'Last - From'Length + 1 loop
         if S (I .. I + From'Length - 1) = From then
            return S (S'First .. I - 1) & To
              & Replace (S (I + From'Length .. S'Last), From, To);
         end if;
      end loop;
      return S;
   end Replace;

   procedure Add_Line (D : in out Doc; S : String; N : Positive := 1) is
   begin
      if D = null then
         D := Line'(Number => N, Body_T => Mk (S), Words => null,
                    Next => null);
         Split (D);
      else
         Add_Line (D.Next, S, N + 1);
      end if;
   end Add_Line;

   procedure Print (D : Doc) is
      Cur : Doc := D;
   begin
      while Cur /= null loop
         Put_Line (Cur.Number'Image & ": [" & Cur.Body_T.S & "]"
                   & Count_Words (Cur.Words)'Image & " words");
         Cur := Cur.Next;
      end loop;
   end Print;

   function Join (D : Doc) return String is
     (if D = null then ""
      elsif D.Next = null then D.Body_T.S
      else D.Body_T.S & " / " & Join (D.Next));

   D : Doc;
   W : null or Word_Cell;
begin
   Add_Line (D, "the cat sat on the mat");
   Add_Line (D, "  leading and trailing  ");
   Add_Line (D, "x");
   Add_Line (D, "the end");
   Print (D);
   Upper (D.Next.Next.Next.Body_T.S);
   Upper (D.Words.Next.W.S);
   Put_Line ("second word: " & D.Words.Next.W.S);
   D.Body_T := Mk (Replace (D.Body_T.S, "the", "a"));
   Split (D);
   D.Next.Body_T := Mk (Replace (D.Next.Body_T.S, " ", "_"));
   Split (D.Next);
   Print (D);
   Put_Line ("joined: " & Join (D));
   W := D.Words;
   while W /= null loop
      Upper (W.W.S (1 .. 1));
      Put (" " & W.W.S);
      W := W.Next;
   end loop;
   New_Line;
   Put_Line ("original first word: " & D.Words.W.S);
   D.Next := D.Next.Next;
   D.Words := null;
   Print (D);
end Opt_Corpus_C06_Text;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1: [the cat sat on the mat] 6 words
--  OUTPUT:  2: [  leading and trailing  ] 3 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [the end] 2 words
--  OUTPUT: second word: CAT
--  OUTPUT:  1: [a cat sat on a mat] 6 words
--  OUTPUT:  2: [__leading_and_trailing__] 1 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [THE END] 2 words
--  OUTPUT: joined: a cat sat on a mat / __leading_and_trailing__ / x / THE END
--  OUTPUT:  A Cat Sat On A Mat
--  OUTPUT: original first word: a
--  OUTPUT:  1: [a cat sat on a mat] 0 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [THE END] 2 words

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1: [the cat sat on the mat] 6 words
--  OUTPUT:  2: [  leading and trailing  ] 3 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [the end] 2 words
--  OUTPUT: second word: CAT
--  OUTPUT:  1: [a cat sat on a mat] 6 words
--  OUTPUT:  2: [__leading_and_trailing__] 1 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [THE END] 2 words
--  OUTPUT: joined: a cat sat on a mat / __leading_and_trailing__ / x / THE END
--  OUTPUT:  A Cat Sat On A Mat
--  OUTPUT: original first word: a
--  OUTPUT:  1: [a cat sat on a mat] 0 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [THE END] 2 words

--  TEST: run -gnatX0 -gnatp
--  OUTPUT:  1: [the cat sat on the mat] 6 words
--  OUTPUT:  2: [  leading and trailing  ] 3 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [the end] 2 words
--  OUTPUT: second word: CAT
--  OUTPUT:  1: [a cat sat on a mat] 6 words
--  OUTPUT:  2: [__leading_and_trailing__] 1 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [THE END] 2 words
--  OUTPUT: joined: a cat sat on a mat / __leading_and_trailing__ / x / THE END
--  OUTPUT:  A Cat Sat On A Mat
--  OUTPUT: original first word: a
--  OUTPUT:  1: [a cat sat on a mat] 0 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [THE END] 2 words

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT:  1: [the cat sat on the mat] 6 words
--  OUTPUT:  2: [  leading and trailing  ] 3 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [the end] 2 words
--  OUTPUT: second word: CAT
--  OUTPUT:  1: [a cat sat on a mat] 6 words
--  OUTPUT:  2: [__leading_and_trailing__] 1 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [THE END] 2 words
--  OUTPUT: joined: a cat sat on a mat / __leading_and_trailing__ / x / THE END
--  OUTPUT:  A Cat Sat On A Mat
--  OUTPUT: original first word: a
--  OUTPUT:  1: [a cat sat on a mat] 0 words
--  OUTPUT:  3: [x] 1 words
--  OUTPUT:  4: [THE END] 2 words
