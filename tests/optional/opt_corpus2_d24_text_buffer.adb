--  Corpus 2 (tools/review7/c/src/d24_text_buffer.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Text buffer as an optional chain of discriminated Line records with a
--  String (1 .. Len) component: split on newlines, slices read and written
--  through optionals, search and replace producing new lines, join,
--  word wrap, centering, line insertion/deletion by index, upper-casing
--  slices in place.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Characters.Handling; use Ada.Characters.Handling;

procedure Opt_Corpus2_D24_Text_Buffer is

   type Line (Len : Natural) is record
      Text : String (1 .. Len);
      Next : null or Line;
   end record;
   subtype Buffer is null or Line;

   function From_Text (S : String) return Buffer is
   begin
      for I in S'Range loop
         if S (I) = '|' then
            return Line'(I - S'First, S (S'First .. I - 1),
                         From_Text (S (I + 1 .. S'Last)));
         end if;
      end loop;
      return Line'(S'Length, S, null);
   end From_Text;

   function Count (B : Buffer) return Natural is
     (if B = null then 0 else 1 + Count (B.Next));

   function Chars (B : Buffer) return Natural is
     (if B = null then 0 else B.Len + Chars (B.Next));

   function Join (B : Buffer; Sep : String) return String is
     (if B = null then ""
      elsif B.Next = null then B.Text
      else B.Text & Sep & Join (B.Next, Sep));

   procedure Print (Title : String; B : Buffer) is
      Cur : Buffer := B;
      N   : Natural := 0;
   begin
      Put_Line ("-- " & Title & " (" & Count (B)'Image & " lines,"
                & Chars (B)'Image & " chars)");
      while Cur /= null loop
         N := N + 1;
         Put_Line (N'Image & ": [" & Cur.Text & "]");
         Cur := Cur.Next;
      end loop;
   end Print;

   function Replace_All (S, Pat, By : String) return String is
   begin
      for I in S'First .. S'Last - Pat'Length + 1 loop
         if S (I .. I + Pat'Length - 1) = Pat then
            return S (S'First .. I - 1) & By
              & Replace_All (S (I + Pat'Length .. S'Last), Pat, By);
         end if;
      end loop;
      return S;
   end Replace_All;

   procedure Replace (B : in out Buffer; Pat, By : String) is
   begin
      if B /= null then
         declare
            New_Text : constant String := Replace_All (B.Text, Pat, By);
         begin
            if New_Text'Length = B.Len then
               B.Text := New_Text;              --  same length: in place
            else
               B := Line'(New_Text'Length, New_Text, B.Next);
            end if;
         end;
         Replace (B.Next, Pat, By);
      end if;
   end Replace;

   procedure Upper_Words (B : in out Buffer; Word : String) is
   begin
      if B = null then
         return;
      end if;
      for I in 1 .. B.Len - Word'Length + 1 loop
         if B.Text (I .. I + Word'Length - 1) = Word then
            B.Text (I .. I + Word'Length - 1) := To_Upper (Word);
         end if;
      end loop;
      Upper_Words (B.Next, Word);
   end Upper_Words;

   function Wrap (S : String; Width : Positive) return Buffer is
      Last : Natural;
   begin
      if S'Length <= Width then
         return (if S'Length = 0 then null else Line'(S'Length, S, null));
      end if;
      Last := S'First + Width;
      while Last > S'First and then S (Last) /= ' ' loop
         Last := Last - 1;
      end loop;
      if Last = S'First then
         Last := S'First + Width;
         return Line'(Width, S (S'First .. Last - 1), Wrap (S (Last .. S'Last), Width));
      end if;
      return Line'(Last - S'First, S (S'First .. Last - 1),
                   Wrap (S (Last + 1 .. S'Last), Width));
   end Wrap;

   function Centered (B : Buffer; Width : Positive) return Buffer is
     (if B = null then null
      else (declare
              Pad : constant Natural := (if B.Len >= Width then 0 else (Width - B.Len) / 2);
            begin
              Line'(B.Len + Pad, (1 .. Pad => ' ') & B.Text, Centered (B.Next, Width))));

   procedure Insert_At (B : in out Buffer; Index : Positive; S : String) is
   begin
      if Index = 1 or else B = null then
         B := Line'(S'Length, S, B);
      else
         Insert_At (B.Next, Index - 1, S);
      end if;
   end Insert_At;

   procedure Delete_At (B : in out Buffer; Index : Positive) is
   begin
      if B = null then
         return;
      elsif Index = 1 then
         B := B.Next;
      else
         Delete_At (B.Next, Index - 1);
      end if;
   end Delete_At;

   function Longest (B : Buffer) return Natural is
     (if B = null then 0 else Natural'Max (B.Len, Longest (B.Next)));

   Doc, Wrapped, Ctr : Buffer;
begin
   Doc := From_Text ("the quick brown fox|jumps over|the lazy dog||end of the text");
   Print ("doc", Doc);

   Replace (Doc, "the", "THE");
   Replace (Doc, "fox", "wolverine");
   Replace (Doc, "dog", "cat");
   Print ("replaced", Doc);

   Upper_Words (Doc, "over");
   Doc.Next.Next.Text (1 .. 3) := "A  ";
   Doc.Text (Doc.Len - 8 .. Doc.Len) := Doc.Text (Doc.Len - 8 .. Doc.Len - 4) & "!!!!";
   Print ("edited slices", Doc);

   Wrapped := Wrap (Join (Doc, " "), 16);
   Print ("wrapped 16", Wrapped);
   Ctr := Centered (Wrapped, Longest (Wrapped) + 4);
   Print ("centered", Ctr);

   Insert_At (Doc, 3, "-- inserted --");
   Insert_At (Doc, 1, "header");
   Insert_At (Doc, 100, "footer");
   Delete_At (Doc, 6);
   Print ("ins/del", Doc);

   --  splice: move wrapped lines 2..3 after the first doc line
   declare
      Part : Buffer := Wrapped.Next;
   begin
      Part.Next.Next := Doc.Next;
      Doc.Next := Part;
      Wrapped.Next := null;
   end;
   Print ("spliced", Doc);
   Print ("wrapped rest", Wrapped);
   Put_Line ("joined: " & Join (Doc, "/"));
   Doc := null; Wrapped := null; Ctr := null;
end Opt_Corpus2_D24_Text_Buffer;

--  TEST: run -gnatX0 -gnatwJ
--  VALGRIND
--  OUTPUT: -- doc ( 5 lines, 56 chars)
--  OUTPUT:  1: [the quick brown fox]
--  OUTPUT:  2: [jumps over]
--  OUTPUT:  3: [the lazy dog]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of the text]
--  OUTPUT: -- replaced ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown wolverine]
--  OUTPUT:  2: [jumps over]
--  OUTPUT:  3: [THE lazy cat]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of THE text]
--  OUTPUT: -- edited slices ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown wolve!!!!]
--  OUTPUT:  2: [jumps OVER]
--  OUTPUT:  3: [A   lazy cat]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of THE text]
--  OUTPUT: -- wrapped 16 ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown]
--  OUTPUT:  2: [wolve!!!! jumps]
--  OUTPUT:  3: [OVER A   lazy]
--  OUTPUT:  4: [cat  end of THE]
--  OUTPUT:  5: [text]
--  OUTPUT: -- centered ( 5 lines, 78 chars)
--  OUTPUT:  1: [  THE quick brown]
--  OUTPUT:  2: [  wolve!!!! jumps]
--  OUTPUT:  3: [   OVER A   lazy]
--  OUTPUT:  4: [  cat  end of THE]
--  OUTPUT:  5: [       text]
--  OUTPUT: -- ins/del ( 7 lines, 88 chars)
--  OUTPUT:  1: [header]
--  OUTPUT:  2: [THE quick brown wolve!!!!]
--  OUTPUT:  3: [jumps OVER]
--  OUTPUT:  4: [-- inserted --]
--  OUTPUT:  5: [A   lazy cat]
--  OUTPUT:  6: [end of THE text]
--  OUTPUT:  7: [footer]
--  OUTPUT: -- spliced ( 9 lines, 116 chars)
--  OUTPUT:  1: [header]
--  OUTPUT:  2: [wolve!!!! jumps]
--  OUTPUT:  3: [OVER A   lazy]
--  OUTPUT:  4: [THE quick brown wolve!!!!]
--  OUTPUT:  5: [jumps OVER]
--  OUTPUT:  6: [-- inserted --]
--  OUTPUT:  7: [A   lazy cat]
--  OUTPUT:  8: [end of THE text]
--  OUTPUT:  9: [footer]
--  OUTPUT: -- wrapped rest ( 1 lines, 15 chars)
--  OUTPUT:  1: [THE quick brown]
--  OUTPUT: joined: header/wolve!!!! jumps/OVER A   lazy/THE quick brown wolve!!!!/jumps OVER/-- inserted --/A   lazy cat/end of THE text/footer

--  TEST: run -gnatX0 -O2 -gnatwJ
--  VALGRIND
--  OUTPUT: -- doc ( 5 lines, 56 chars)
--  OUTPUT:  1: [the quick brown fox]
--  OUTPUT:  2: [jumps over]
--  OUTPUT:  3: [the lazy dog]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of the text]
--  OUTPUT: -- replaced ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown wolverine]
--  OUTPUT:  2: [jumps over]
--  OUTPUT:  3: [THE lazy cat]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of THE text]
--  OUTPUT: -- edited slices ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown wolve!!!!]
--  OUTPUT:  2: [jumps OVER]
--  OUTPUT:  3: [A   lazy cat]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of THE text]
--  OUTPUT: -- wrapped 16 ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown]
--  OUTPUT:  2: [wolve!!!! jumps]
--  OUTPUT:  3: [OVER A   lazy]
--  OUTPUT:  4: [cat  end of THE]
--  OUTPUT:  5: [text]
--  OUTPUT: -- centered ( 5 lines, 78 chars)
--  OUTPUT:  1: [  THE quick brown]
--  OUTPUT:  2: [  wolve!!!! jumps]
--  OUTPUT:  3: [   OVER A   lazy]
--  OUTPUT:  4: [  cat  end of THE]
--  OUTPUT:  5: [       text]
--  OUTPUT: -- ins/del ( 7 lines, 88 chars)
--  OUTPUT:  1: [header]
--  OUTPUT:  2: [THE quick brown wolve!!!!]
--  OUTPUT:  3: [jumps OVER]
--  OUTPUT:  4: [-- inserted --]
--  OUTPUT:  5: [A   lazy cat]
--  OUTPUT:  6: [end of THE text]
--  OUTPUT:  7: [footer]
--  OUTPUT: -- spliced ( 9 lines, 116 chars)
--  OUTPUT:  1: [header]
--  OUTPUT:  2: [wolve!!!! jumps]
--  OUTPUT:  3: [OVER A   lazy]
--  OUTPUT:  4: [THE quick brown wolve!!!!]
--  OUTPUT:  5: [jumps OVER]
--  OUTPUT:  6: [-- inserted --]
--  OUTPUT:  7: [A   lazy cat]
--  OUTPUT:  8: [end of THE text]
--  OUTPUT:  9: [footer]
--  OUTPUT: -- wrapped rest ( 1 lines, 15 chars)
--  OUTPUT:  1: [THE quick brown]
--  OUTPUT: joined: header/wolve!!!! jumps/OVER A   lazy/THE quick brown wolve!!!!/jumps OVER/-- inserted --/A   lazy cat/end of THE text/footer

--  TEST: run -gnatX0 -gnatp -gnatwJ
--  OUTPUT: -- doc ( 5 lines, 56 chars)
--  OUTPUT:  1: [the quick brown fox]
--  OUTPUT:  2: [jumps over]
--  OUTPUT:  3: [the lazy dog]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of the text]
--  OUTPUT: -- replaced ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown wolverine]
--  OUTPUT:  2: [jumps over]
--  OUTPUT:  3: [THE lazy cat]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of THE text]
--  OUTPUT: -- edited slices ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown wolve!!!!]
--  OUTPUT:  2: [jumps OVER]
--  OUTPUT:  3: [A   lazy cat]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of THE text]
--  OUTPUT: -- wrapped 16 ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown]
--  OUTPUT:  2: [wolve!!!! jumps]
--  OUTPUT:  3: [OVER A   lazy]
--  OUTPUT:  4: [cat  end of THE]
--  OUTPUT:  5: [text]
--  OUTPUT: -- centered ( 5 lines, 78 chars)
--  OUTPUT:  1: [  THE quick brown]
--  OUTPUT:  2: [  wolve!!!! jumps]
--  OUTPUT:  3: [   OVER A   lazy]
--  OUTPUT:  4: [  cat  end of THE]
--  OUTPUT:  5: [       text]
--  OUTPUT: -- ins/del ( 7 lines, 88 chars)
--  OUTPUT:  1: [header]
--  OUTPUT:  2: [THE quick brown wolve!!!!]
--  OUTPUT:  3: [jumps OVER]
--  OUTPUT:  4: [-- inserted --]
--  OUTPUT:  5: [A   lazy cat]
--  OUTPUT:  6: [end of THE text]
--  OUTPUT:  7: [footer]
--  OUTPUT: -- spliced ( 9 lines, 116 chars)
--  OUTPUT:  1: [header]
--  OUTPUT:  2: [wolve!!!! jumps]
--  OUTPUT:  3: [OVER A   lazy]
--  OUTPUT:  4: [THE quick brown wolve!!!!]
--  OUTPUT:  5: [jumps OVER]
--  OUTPUT:  6: [-- inserted --]
--  OUTPUT:  7: [A   lazy cat]
--  OUTPUT:  8: [end of THE text]
--  OUTPUT:  9: [footer]
--  OUTPUT: -- wrapped rest ( 1 lines, 15 chars)
--  OUTPUT:  1: [THE quick brown]
--  OUTPUT: joined: header/wolve!!!! jumps/OVER A   lazy/THE quick brown wolve!!!!/jumps OVER/-- inserted --/A   lazy cat/end of THE text/footer

--  TEST: run -gnatX0 -gnatp -O2 -gnatwJ
--  OUTPUT: -- doc ( 5 lines, 56 chars)
--  OUTPUT:  1: [the quick brown fox]
--  OUTPUT:  2: [jumps over]
--  OUTPUT:  3: [the lazy dog]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of the text]
--  OUTPUT: -- replaced ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown wolverine]
--  OUTPUT:  2: [jumps over]
--  OUTPUT:  3: [THE lazy cat]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of THE text]
--  OUTPUT: -- edited slices ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown wolve!!!!]
--  OUTPUT:  2: [jumps OVER]
--  OUTPUT:  3: [A   lazy cat]
--  OUTPUT:  4: []
--  OUTPUT:  5: [end of THE text]
--  OUTPUT: -- wrapped 16 ( 5 lines, 62 chars)
--  OUTPUT:  1: [THE quick brown]
--  OUTPUT:  2: [wolve!!!! jumps]
--  OUTPUT:  3: [OVER A   lazy]
--  OUTPUT:  4: [cat  end of THE]
--  OUTPUT:  5: [text]
--  OUTPUT: -- centered ( 5 lines, 78 chars)
--  OUTPUT:  1: [  THE quick brown]
--  OUTPUT:  2: [  wolve!!!! jumps]
--  OUTPUT:  3: [   OVER A   lazy]
--  OUTPUT:  4: [  cat  end of THE]
--  OUTPUT:  5: [       text]
--  OUTPUT: -- ins/del ( 7 lines, 88 chars)
--  OUTPUT:  1: [header]
--  OUTPUT:  2: [THE quick brown wolve!!!!]
--  OUTPUT:  3: [jumps OVER]
--  OUTPUT:  4: [-- inserted --]
--  OUTPUT:  5: [A   lazy cat]
--  OUTPUT:  6: [end of THE text]
--  OUTPUT:  7: [footer]
--  OUTPUT: -- spliced ( 9 lines, 116 chars)
--  OUTPUT:  1: [header]
--  OUTPUT:  2: [wolve!!!! jumps]
--  OUTPUT:  3: [OVER A   lazy]
--  OUTPUT:  4: [THE quick brown wolve!!!!]
--  OUTPUT:  5: [jumps OVER]
--  OUTPUT:  6: [-- inserted --]
--  OUTPUT:  7: [A   lazy cat]
--  OUTPUT:  8: [end of THE text]
--  OUTPUT:  9: [footer]
--  OUTPUT: -- wrapped rest ( 1 lines, 15 chars)
--  OUTPUT:  1: [THE quick brown]
--  OUTPUT: joined: header/wolve!!!! jumps/OVER A   lazy/THE quick brown wolve!!!!/jumps OVER/-- inserted --/A   lazy cat/end of THE text/footer
