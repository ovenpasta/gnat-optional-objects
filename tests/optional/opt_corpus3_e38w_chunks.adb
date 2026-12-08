--  Review 8 corpus program (tools/review8/c/src/e38w_chunks.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  A string builder made of variable-sized chunks: an indefinite record
--  type with a length discriminant and an optional link to the next
--  chunk. Append (with coalescing of small chunks), To_String, Insert at
--  a position (splitting a chunk), Delete a range, search, replace all,
--  compaction, comparison of builders.
--  e38w: copy of e38_chunks with the two verifier false rejections
--  rewritten (repro/e38_slice_concat_decl.adb, e38_indefinite_copy_decl.adb).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E38w_Chunks is

   type Chunk (N : Natural) is record
      S    : String (1 .. N);
      Next : null or Chunk;
   end record;

   subtype Rope is null or Chunk;

   Small : constant := 8;

   function Length (R : Rope) return Natural is
     (if R = null then 0 else R.N + Length (R.Next));

   function Chunks (R : Rope) return Natural is
     (if R = null then 0 else 1 + Chunks (R.Next));

   function To_String (R : Rope) return String is
     (if R = null then "" else R.S & To_String (R.Next));

   function Make (S : String; Next : Rope := null) return Chunk is
     (N => S'Length, S => S, Next => Next);

   procedure Append (R : in out Rope; S : String) is
   begin
      if S'Length = 0 then
         return;
      elsif R = null then
         R := Make (S);
      elsif R.Next = null and then R.N + S'Length <= Small then
         --  coalesce into the last chunk: the discriminant changes, so the
         --  whole chunk is replaced
         R := Make (R.S & S);
      else
         Append (R.Next, S);
      end if;
   end Append;

   --  insert S before position Pos (1-based, Pos = Length + 1 appends)

   procedure Insert (R : in out Rope; Pos : Positive; S : String) is
   begin
      if R = null then
         R := Make (S);
      elsif Pos > R.N + 1 then
         Insert (R.Next, Pos - R.N, S);
      elsif Pos = 1 then
         R := Make (S, R);
      elsif Pos = R.N + 1 then
         R.Next := Make (S, R.Next);
      else
         declare
            Head : constant String := R.S (1 .. Pos - 1);
            Tail : constant String := R.S (Pos .. R.N);
            Rest : constant Rope := R.Next;
         begin
            R := Make (Head, Make (S, Make (Tail, Rest)));
         end;
      end if;
   end Insert;

   --  delete Count characters starting at Pos

   procedure Delete (R : in out Rope; Pos : Positive; Count : Natural) is
   begin
      if R = null or else Count = 0 then
         return;
      elsif Pos > R.N then
         Delete (R.Next, Pos - R.N, Count);
      else
         declare
            Here  : constant Natural := Natural'Min (Count, R.N - Pos + 1);
            Full  : constant String := R.S;   --  e38w: rewrite of the rejected slices
            Kept  : constant String := Full (1 .. Pos - 1) & Full (Pos + Here .. Full'Last);
         begin
            if Kept'Length = 0 then
               R := R.Next;
               Delete (R, 1, Count - Here);
            else
               R := Make (Kept, R.Next);
               Delete (R.Next, 1, Count - Here);
            end if;
         end;
      end if;
   end Delete;

   function Find (R : Rope; Pattern : String; From : Positive := 1) return Natural is
      S : constant String := To_String (R);
   begin
      for I in From .. S'Last - Pattern'Length + 1 loop
         if S (I .. I + Pattern'Length - 1) = Pattern then
            return I;
         end if;
      end loop;
      return 0;
   end Find;

   procedure Replace_All (R : in out Rope; Pattern, By : String) is
      P : Natural := Find (R, Pattern);
      N : Natural := 0;
   begin
      while P /= 0 loop
         Delete (R, P, Pattern'Length);
         Insert (R, P, By);
         N := N + 1;
         P := Find (R, Pattern, P + By'Length);
      end loop;
      Put_Line ("  replaced" & N'Image & " x """ & Pattern & """");
   end Replace_All;

   --  merge neighbouring chunks while the result stays below 2*Small

   procedure Compact (R : in out Rope) is
   begin
      if R = null or else R.Next = null then
         return;
      end if;
      if R.N + R.Next.N <= 2 * Small then
         R := Make (R.S & R.Next.S, R.Next.Next);
         Compact (R);
      else
         Compact (R.Next);
      end if;
   end Compact;

   procedure Show (Title : String; R : Rope) is
      Cur : Rope := R;
   begin
      Put (Title & " [" & Length (R)'Image & " /" & Chunks (R)'Image & "] ");
      while Cur /= null loop
         Put ("<" & Cur.S & ">");
         Cur := Cur.Next;
      end loop;
      New_Line;
   end Show;

   function Upper (R : Rope) return Rope is
   begin
      if R = null then
         return null;
      end if;
      declare
         C : Rope := R;   --  e38w: was C : Chunk := R (rejected)
      begin
         for Ch of C.S loop
            if Ch in 'a' .. 'z' then
               Ch := Character'Val (Character'Pos (Ch) - 32);
            end if;
         end loop;
         C.Next := Upper (R.Next);
         return C;
      end;
   end Upper;

   B, B2 : Rope;
begin
   for W of String'("Ada") loop
      Append (B, (1 => W));
   end loop;
   Append (B, " is a ");
   Append (B, "programming language ");
   Append (B, "designed for ");
   Append (B, "safety");
   Show ("built", B);
   Put_Line ("text: " & To_String (B));

   Insert (B, 10, "general ");
   Insert (B, 1, ">> ");
   Insert (B, Length (B) + 1, ".");
   Show ("inserted", B);

   Delete (B, 4, 4);
   Show ("deleted", B);
   Delete (B, 5, 25);
   Show ("deleted more", B);

   B2 := B;
   Replace_All (B2, "a", "AA");
   Show ("b2", B2);
   Show ("b", B);
   Put_Line ("equal: " & Boolean'Image (B = B2)
             & " same text: " & Boolean'Image (To_String (B) = To_String (B2)));

   Compact (B2);
   Show ("compacted", B2);
   B2 := Upper (B2);
   Show ("upper", B2);

   declare
      Parts : array (1 .. 3) of Rope;
   begin
      Parts (1) := Make ("one");
      Parts (2) := Make ("two", Make ("three"));
      Parts (3) := Parts (2);
      Append (Parts (3), "four");
      Insert (Parts (3).Next, 2, "-");
      for P of Parts loop
         Show ("part", P);
      end loop;
      Parts (1).Next := Parts (3);
      Parts (3) := null;
      Show ("joined", Parts (1));
   end;
   B := null;
   Put_Line ("b empty: " & Boolean'Image (B = null) & Length (B)'Image);
end Opt_Corpus3_E38w_Chunks;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: built [ 49 / 5] <Ada>< is a ><programming language ><designed for ><safety>
--  OUTPUT: text: Ada is a programming language designed for safety
--  OUTPUT: inserted [ 61 / 8] <>> ><Ada>< is a ><general ><programming language ><designed for ><safety><.>
--  OUTPUT: deleted [ 57 / 7] <>> ><is a ><general ><programming language ><designed for ><safety><.>
--  OUTPUT: deleted more [ 32 / 6] <>> ><i><anguage ><designed for ><safety><.>
--  OUTPUT:   replaced 3 x "a"
--  OUTPUT: b2 [ 35 / 11] <>> ><i><AA><ngu><AA><ge ><designed for ><s><AA><fety><.>
--  OUTPUT: b [ 32 / 6] <>> ><i><anguage ><designed for ><safety><.>
--  OUTPUT: equal: FALSE same text: FALSE
--  OUTPUT: compacted [ 35 / 3] <>> iAAnguAAge ><designed for sAA><fety.>
--  OUTPUT: upper [ 35 / 3] <>> IAANGUAAGE ><DESIGNED FOR SAA><FETY.>
--  OUTPUT: part [ 3 / 1] <one>
--  OUTPUT: part [ 8 / 2] <two><three>
--  OUTPUT: part [ 13 / 5] <two><t><-><hree><four>
--  OUTPUT: joined [ 16 / 6] <one><two><t><-><hree><four>
--  OUTPUT: b empty: TRUE 0

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: built [ 49 / 5] <Ada>< is a ><programming language ><designed for ><safety>
--  OUTPUT: text: Ada is a programming language designed for safety
--  OUTPUT: inserted [ 61 / 8] <>> ><Ada>< is a ><general ><programming language ><designed for ><safety><.>
--  OUTPUT: deleted [ 57 / 7] <>> ><is a ><general ><programming language ><designed for ><safety><.>
--  OUTPUT: deleted more [ 32 / 6] <>> ><i><anguage ><designed for ><safety><.>
--  OUTPUT:   replaced 3 x "a"
--  OUTPUT: b2 [ 35 / 11] <>> ><i><AA><ngu><AA><ge ><designed for ><s><AA><fety><.>
--  OUTPUT: b [ 32 / 6] <>> ><i><anguage ><designed for ><safety><.>
--  OUTPUT: equal: FALSE same text: FALSE
--  OUTPUT: compacted [ 35 / 3] <>> iAAnguAAge ><designed for sAA><fety.>
--  OUTPUT: upper [ 35 / 3] <>> IAANGUAAGE ><DESIGNED FOR SAA><FETY.>
--  OUTPUT: part [ 3 / 1] <one>
--  OUTPUT: part [ 8 / 2] <two><three>
--  OUTPUT: part [ 13 / 5] <two><t><-><hree><four>
--  OUTPUT: joined [ 16 / 6] <one><two><t><-><hree><four>
--  OUTPUT: b empty: TRUE 0
