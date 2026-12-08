--  Review 8 corpus program (tools/review8/c/src/e28_textwrap.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Text wrapping: split a paragraph into an optional list of words,
--  greedy line breaking into a list of lines (each holding its own word
--  list), full justification, minimum-raggedness breaking by dynamic
--  programming over an array of optional word records, hyphen-free
--  long-word splitting, word frequency list kept sorted.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E28_Textwrap is

   Max_Word : constant := 16;

   type Word is record
      Text : String (1 .. Max_Word);
      Len  : Natural;
      Next : null or Word;
   end record;

   subtype Words is null or Word;

   type Line is record
      Number : Positive;
      First  : Words;          --  the words of the line
      Width  : Natural := 0;   --  letters + single spaces
      Next   : null or Line;
   end record;

   subtype Lines is null or Line;

   function Text_Of (W : Word) return String is (W.Text (1 .. W.Len));

   procedure Append (L : in out Words; S : String) is
   begin
      if L = null then
         declare
            W : Word;
         begin
            W.Text := (others => ' ');
            W.Text (1 .. S'Length) := S;
            W.Len := S'Length;
            W.Next := null;
            L := W;
         end;
      else
         Append (L.Next, S);
      end if;
   end Append;

   function Split (S : String) return Words is
      R     : Words;
      Start : Natural := 0;
   begin
      for I in S'Range loop
         if S (I) /= ' ' and then Start = 0 then
            Start := I;
         end if;
         if Start /= 0 and then (S (I) = ' ' or else I = S'Last) then
            declare
               Stop : constant Positive := (if S (I) = ' ' then I - 1 else I);
               P    : Positive := Start;
            begin
               --  words longer than Max_Word are cut into pieces
               while P <= Stop loop
                  Append (R, S (P .. Natural'Min (Stop, P + Max_Word - 1)));
                  P := P + Max_Word;
               end loop;
            end;
            Start := 0;
         end if;
      end loop;
      return R;
   end Split;

   function Count (L : Words) return Natural is
     (if L = null then 0 else 1 + Count (L.Next));

   --  greedy breaking

   function Greedy (L : Words; Width : Positive) return Lines is
      Result  : Lines;
      Cur     : Words := L;
      Current : Line := (Number => 1, First => null, Width => 0, Next => null);
      N       : Positive := 1;

      procedure Flush is
         procedure Add_Last (Ls : in out Lines) is
         begin
            if Ls = null then
               Ls := Current;
            else
               Add_Last (Ls.Next);
            end if;
         end Add_Last;
      begin
         if Current.First /= null then
            Add_Last (Result);
            N := N + 1;
            Current := (Number => N, First => null, Width => 0, Next => null);
         end if;
      end Flush;
   begin
      while Cur /= null loop
         if Current.Width > 0 and then Current.Width + 1 + Cur.Len > Width then
            Flush;
         end if;
         Append (Current.First, Text_Of (Cur));
         Current.Width := (if Current.Width = 0 then Cur.Len else Current.Width + 1 + Cur.Len);
         Cur := Cur.Next;
      end loop;
      Flush;
      return Result;
   end Greedy;

   function Join (L : Words) return String is
     (if L = null then ""
      elsif L.Next = null then Text_Of (L)
      else Text_Of (L) & " " & Join (L.Next));

   function Justify (Ln : Line; Width : Positive) return String is
      Gaps   : constant Natural := Count (Ln.First) - 1;
      Extra  : constant Natural := Width - Ln.Width;
      Result : String (1 .. Width) := (others => ' ');
      Pos    : Positive := 1;
      Cur    : Words := Ln.First;
      G      : Natural := 0;
   begin
      if Gaps = 0 then
         return Text_Of (Ln.First) & (1 .. Extra => ' ');
      end if;
      while Cur /= null loop
         Result (Pos .. Pos + Cur.Len - 1) := Text_Of (Cur);
         Pos := Pos + Cur.Len;
         if Cur.Next /= null then
            G := G + 1;
            Pos := Pos + 1 + Extra / Gaps + (if G <= Extra mod Gaps then 1 else 0);
         end if;
         Cur := Cur.Next;
      end loop;
      return Result;
   end Justify;

   procedure Show (Ls : Lines; Width : Positive; Justified : Boolean) is
      Cur : Lines := Ls;
   begin
      while Cur /= null loop
         if Justified and then Cur.Next /= null then
            Put_Line ("|" & Justify (Cur, Width) & "|");
         else
            declare
               S : constant String := Join (Cur.First);
            begin
               Put_Line ("|" & S & (1 .. Width - S'Length => ' ') & "|");
            end;
         end if;
         Cur := Cur.Next;
      end loop;
   end Show;

   --  minimum raggedness: cost = sum over lines (except last) of slack^2

   function Optimal (L : Words; Width : Positive) return Lines is
      N : constant Natural := Count (L);
      type Opt_Word_Array is array (1 .. N) of Words;
      W    : Opt_Word_Array;
      Cost : array (1 .. N + 1) of Natural := (others => Natural'Last);
      Brk  : array (1 .. N) of Positive := (others => 1);
      Cur  : Words := L;
      Res  : Lines;
   begin
      for I in 1 .. N loop
         W (I) := Cur;
         W (I).Next := null;
         Cur := Cur.Next;
      end loop;
      Cost (N + 1) := 0;
      for I in reverse 1 .. N loop
         declare
            Len : Natural := 0;
         begin
            for J in I .. N loop
               Len := Len + W (J).Len + (if J > I then 1 else 0);
               exit when Len > Width;
               declare
                  Slack : constant Natural := Width - Len;
                  C     : constant Natural :=
                    (if J = N then 0 else Slack * Slack);
               begin
                  if Cost (J + 1) /= Natural'Last and then C + Cost (J + 1) < Cost (I) then
                     Cost (I) := C + Cost (J + 1);
                     Brk (I) := J;
                  end if;
               end;
            end loop;
         end;
      end loop;
      Put_Line ("optimal cost" & Cost (1)'Image);
      declare
         I : Positive := 1;
         Num : Positive := 1;
         procedure Add (Ls : in out Lines; Ln : Line) is
         begin
            if Ls = null then
               Ls := Ln;
            else
               Add (Ls.Next, Ln);
            end if;
         end Add;
      begin
         while I <= N loop
            declare
               Ln : Line := (Number => Num, First => null, Width => 0, Next => null);
            begin
               for J in I .. Brk (I) loop
                  Append (Ln.First, Text_Of (W (J)));
                  Ln.Width := Ln.Width + W (J).Len + (if J > I then 1 else 0);
               end loop;
               Add (Res, Ln);
               I := Brk (I) + 1;
               Num := Num + 1;
            end;
         end loop;
      end;
      return Res;
   end Optimal;

   function Greedy_Cost (Ls : Lines; Width : Positive) return Natural is
      Cur : Lines := Ls;
      C   : Natural := 0;
   begin
      while Cur /= null and then Cur.Next /= null loop
         C := C + (Width - Cur.Width) ** 2;
         Cur := Cur.Next;
      end loop;
      return C;
   end Greedy_Cost;

   --  word frequencies, list kept sorted by text

   type Freq is record
      W     : Word;
      Times : Positive;
      Next  : null or Freq;
   end record;

   procedure Bump (F : in out null or Freq; W : Word) is
   begin
      if F = null or else Text_Of (W) < Text_Of (F.W) then
         F := Freq'(W => W, Times => 1, Next => F);
         F.W.Next := null;
      elsif Text_Of (W) = Text_Of (F.W) then
         F.Times := F.Times + 1;
      else
         Bump (F.Next, W);
      end if;
   end Bump;

   Para : constant String :=
     "the quick brown fox jumps over the lazy dog and the dog sleeps while "
     & "the fox runs far away into the incomprehensibilities of the forest "
     & "where nobody can find it again until the morning comes";

   Ws   : Words := Split (Para);
   G, O : Lines;
   F    : null or Freq;
   Cur  : Words;
begin
   Put_Line ("words" & Count (Ws)'Image);
   for Width in Positive range 20 .. 22 loop
      if Width /= 21 then
         G := Greedy (Ws, Width);
         Put_Line ("greedy width" & Width'Image & " cost" & Greedy_Cost (G, Width)'Image);
         Show (G, Width, Justified => True);
         O := Optimal (Ws, Width);
         Show (O, Width, Justified => False);
      end if;
   end loop;

   Cur := Ws;
   while Cur /= null loop
      Bump (F, Cur);
      Cur := Cur.Next;
   end loop;
   declare
      P : null or Freq := F;
   begin
      Put ("repeated:");
      while P /= null loop
         if P.Times > 1 then
            Put (" " & Text_Of (P.W) & P.Times'Image);
         end if;
         P := P.Next;
      end loop;
      New_Line;
   end;

   --  drop every word "the" from the list
   declare
      procedure Drop (L : in out Words; S : String) is
      begin
         if L /= null then
            if Text_Of (L) = S then
               L := L.Next;
               Drop (L, S);
            else
               Drop (L.Next, S);
            end if;
         end if;
      end Drop;
   begin
      Drop (Ws, "the");
      Put_Line ("without 'the':" & Count (Ws)'Image);
      Show (Greedy (Ws, 30), 30, Justified => True);
   end;
end Opt_Corpus3_E28_Textwrap;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: words 36
--  OUTPUT: greedy width 20 cost 49
--  OUTPUT: |the  quick brown fox|
--  OUTPUT: |jumps  over the lazy|
--  OUTPUT: |dog   and   the  dog|
--  OUTPUT: |sleeps while the fox|
--  OUTPUT: |runs  far  away into|
--  OUTPUT: |the incomprehensibil|
--  OUTPUT: |ities  of the forest|
--  OUTPUT: |where   nobody   can|
--  OUTPUT: |find  it again until|
--  OUTPUT: |the morning comes   |
--  OUTPUT: optimal cost 49
--  OUTPUT: |the quick brown fox |
--  OUTPUT: |jumps over the lazy |
--  OUTPUT: |dog and the dog     |
--  OUTPUT: |sleeps while the fox|
--  OUTPUT: |runs far away into  |
--  OUTPUT: |the incomprehensibil|
--  OUTPUT: |ities of the forest |
--  OUTPUT: |where nobody can    |
--  OUTPUT: |find it again until |
--  OUTPUT: |the morning comes   |
--  OUTPUT: greedy width 22 cost 173
--  OUTPUT: |the  quick  brown  fox|
--  OUTPUT: |jumps  over  the  lazy|
--  OUTPUT: |dog and the dog sleeps|
--  OUTPUT: |while the fox runs far|
--  OUTPUT: |away      into     the|
--  OUTPUT: |incomprehensibil ities|
--  OUTPUT: |of  the  forest  where|
--  OUTPUT: |nobody   can  find  it|
--  OUTPUT: |again     until    the|
--  OUTPUT: |morning comes         |
--  OUTPUT: optimal cost 117
--  OUTPUT: |the quick brown fox   |
--  OUTPUT: |jumps over the lazy   |
--  OUTPUT: |dog and the dog       |
--  OUTPUT: |sleeps while the fox  |
--  OUTPUT: |runs far away into    |
--  OUTPUT: |the incomprehensibil  |
--  OUTPUT: |ities of the forest   |
--  OUTPUT: |where nobody can find |
--  OUTPUT: |it again until the    |
--  OUTPUT: |morning comes         |
--  OUTPUT: repeated: dog 2 fox 2 the 7
--  OUTPUT: without 'the': 29
--  OUTPUT: |quick  brown  fox  jumps  over|
--  OUTPUT: |lazy  dog and dog sleeps while|
--  OUTPUT: |fox   runs   far   away   into|
--  OUTPUT: |incomprehensibil    ities   of|
--  OUTPUT: |forest  where  nobody can find|
--  OUTPUT: |it again until morning comes  |

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: words 36
--  OUTPUT: greedy width 20 cost 49
--  OUTPUT: |the  quick brown fox|
--  OUTPUT: |jumps  over the lazy|
--  OUTPUT: |dog   and   the  dog|
--  OUTPUT: |sleeps while the fox|
--  OUTPUT: |runs  far  away into|
--  OUTPUT: |the incomprehensibil|
--  OUTPUT: |ities  of the forest|
--  OUTPUT: |where   nobody   can|
--  OUTPUT: |find  it again until|
--  OUTPUT: |the morning comes   |
--  OUTPUT: optimal cost 49
--  OUTPUT: |the quick brown fox |
--  OUTPUT: |jumps over the lazy |
--  OUTPUT: |dog and the dog     |
--  OUTPUT: |sleeps while the fox|
--  OUTPUT: |runs far away into  |
--  OUTPUT: |the incomprehensibil|
--  OUTPUT: |ities of the forest |
--  OUTPUT: |where nobody can    |
--  OUTPUT: |find it again until |
--  OUTPUT: |the morning comes   |
--  OUTPUT: greedy width 22 cost 173
--  OUTPUT: |the  quick  brown  fox|
--  OUTPUT: |jumps  over  the  lazy|
--  OUTPUT: |dog and the dog sleeps|
--  OUTPUT: |while the fox runs far|
--  OUTPUT: |away      into     the|
--  OUTPUT: |incomprehensibil ities|
--  OUTPUT: |of  the  forest  where|
--  OUTPUT: |nobody   can  find  it|
--  OUTPUT: |again     until    the|
--  OUTPUT: |morning comes         |
--  OUTPUT: optimal cost 117
--  OUTPUT: |the quick brown fox   |
--  OUTPUT: |jumps over the lazy   |
--  OUTPUT: |dog and the dog       |
--  OUTPUT: |sleeps while the fox  |
--  OUTPUT: |runs far away into    |
--  OUTPUT: |the incomprehensibil  |
--  OUTPUT: |ities of the forest   |
--  OUTPUT: |where nobody can find |
--  OUTPUT: |it again until the    |
--  OUTPUT: |morning comes         |
--  OUTPUT: repeated: dog 2 fox 2 the 7
--  OUTPUT: without 'the': 29
--  OUTPUT: |quick  brown  fox  jumps  over|
--  OUTPUT: |lazy  dog and dog sleeps while|
--  OUTPUT: |fox   runs   far   away   into|
--  OUTPUT: |incomprehensibil    ities   of|
--  OUTPUT: |forest  where  nobody can find|
--  OUTPUT: |it again until morning comes  |
