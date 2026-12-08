--  Corpus 2 (tools/review7/c/src/d41_undo.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Text editor model with undo/redo: a document is a record holding an
--  optional list of lines (fixed-length strings with a length field), an
--  optional selection and an optional clipboard; each edit pushes a full
--  copy of the document onto an optional undo stack; undo/redo move
--  snapshots between stacks. Copy semantics are checked by modifying the
--  current document after saving snapshots and comparing.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D41_Undo is

   Max : constant := 40;

   type Line is record
      Len  : Natural := 0;
      Text : String (1 .. Max) := (others => ' ');
      Next : null or Line;
   end record;

   type Selection is record
      From_Line, To_Line : Positive;
   end record;

   type Document is record
      Lines     : null or Line;
      Sel       : null or Selection;
      Clipboard : null or Line;
      Version   : Natural := 0;
   end record;

   type Snapshot is record
      Doc   : Document;
      Label : String (1 .. 12);
      Below : null or Snapshot;
   end record;
   subtype Stack is null or Snapshot;

   function Mk (S : String; Next : null or Line := null) return Line is
      L : Line;
   begin
      L.Len := S'Length;
      L.Text (1 .. S'Length) := S;
      L.Next := Next;
      return L;
   end Mk;

   function Text_Of (L : Line) return String is (L.Text (1 .. L.Len));

   function Count (L : null or Line) return Natural is
     (if L = null then 0 else 1 + Count (L.Next));

   function Render (D : Document) return String is
      function Go (L : null or Line) return String is
        (if L = null then "" else "[" & Text_Of (L) & "]" & Go (L.Next));
   begin
      return "v" & D.Version'Image & " " & Go (D.Lines)
        & (if D.Sel /= null then " sel" & D.Sel.From_Line'Image & ".." & D.Sel.To_Line'Image else "")
        & (if D.Clipboard /= null then " clip" & Count (D.Clipboard)'Image else "");
   end Render;

   Doc        : Document;
   Undo, Redo : Stack;

   procedure Checkpoint (Label : String) is
      Lab : String (1 .. 12) := (others => ' ');
   begin
      Lab (1 .. Label'Length) := Label;
      Undo := Snapshot'(Doc => Doc, Label => Lab, Below => Undo);
      Redo := null;
      Doc.Version := Doc.Version + 1;
   end Checkpoint;

   procedure Do_Undo is
   begin
      if Undo /= null then
         Redo := Snapshot'(Doc => Doc, Label => Undo.Label, Below => Redo);
         Doc := Undo.Doc;
         Undo := Undo.Below;
      end if;
   end Do_Undo;

   procedure Do_Redo is
   begin
      if Redo /= null then
         Undo := Snapshot'(Doc => Doc, Label => Redo.Label, Below => Undo);
         Doc := Redo.Doc;
         Redo := Redo.Below;
      end if;
   end Do_Redo;

   procedure Append_Line (L : in out null or Line; S : String) is
   begin
      if L = null then
         L := Mk (S);
      else
         Append_Line (L.Next, S);
      end if;
   end Append_Line;

   procedure Insert_At (L : in out null or Line; N : Positive; S : String) is
   begin
      if N = 1 or else L = null then
         L := Mk (S, L);
      else
         Insert_At (L.Next, N - 1, S);
      end if;
   end Insert_At;

   --  Cut lines From .. To into the clipboard
   procedure Cut (L : in out null or Line; From, To : Positive;
                  Clip : in out null or Line) is
   begin
      if L = null then
         return;
      elsif From > 1 then
         Cut (L.Next, From - 1, To - 1, Clip);
      else
         Append_Line (Clip, Text_Of (L));
         L := L.Next;
         if To > 1 then
            Cut (L, 1, To - 1, Clip);
         end if;
      end if;
   end Cut;

   procedure Paste (L : in out null or Line; At_Line : Positive; Clip : null or Line) is
      Cur : null or Line := Clip;
      N   : Positive := At_Line;
   begin
      while Cur /= null loop
         Insert_At (L, N, Text_Of (Cur));
         N := N + 1;
         Cur := Cur.Next;
      end loop;
   end Paste;

   procedure Upcase_Line (L : in out null or Line; N : Positive) is
   begin
      if L /= null then
         if N = 1 then
            for I in 1 .. L.Len loop
               if L.Text (I) in 'a' .. 'z' then
                  L.Text (I) := Character'Val (Character'Pos (L.Text (I)) - 32);
               end if;
            end loop;
         else
            Upcase_Line (L.Next, N - 1);
         end if;
      end if;
   end Upcase_Line;

   function Depth (S : Stack) return Natural is
     (if S = null then 0 else 1 + Depth (S.Below));

   Saved : Document;
begin
   Checkpoint ("init");
   Append_Line (Doc.Lines, "first line");
   Append_Line (Doc.Lines, "second line");
   Append_Line (Doc.Lines, "third line");
   Put_Line (Render (Doc));

   Checkpoint ("insert");
   Insert_At (Doc.Lines, 2, "inserted");
   Put_Line (Render (Doc));

   Checkpoint ("select+cut");
   Doc.Sel := Selection'(2, 3);
   Cut (Doc.Lines, Doc.Sel.From_Line, Doc.Sel.To_Line, Doc.Clipboard);
   Doc.Sel := null;
   Put_Line (Render (Doc));

   Checkpoint ("paste");
   Paste (Doc.Lines, 1, Doc.Clipboard);
   Put_Line (Render (Doc));
   Saved := Doc;

   Checkpoint ("upcase");
   Upcase_Line (Doc.Lines, 1);
   Upcase_Line (Doc.Lines, 4);
   Put_Line (Render (Doc));
   Put_Line ("saved unchanged: " & Render (Saved));
   Put_Line ("undo depth" & Depth (Undo)'Image);

   for I in 1 .. 3 loop
      Do_Undo;
      Put_Line ("undo -> " & Render (Doc));
   end loop;
   Do_Redo;
   Put_Line ("redo -> " & Render (Doc));
   Checkpoint ("branch");
   Doc.Lines.Next := null;
   Put_Line ("branch -> " & Render (Doc) & " redo empty " & Boolean'Image (Redo = null));
   while Undo /= null loop
      Do_Undo;
   end loop;
   Put_Line ("all undone -> " & Render (Doc) & " redo depth" & Depth (Redo)'Image);
   while Redo /= null loop
      Do_Redo;
   end loop;
   Put_Line ("all redone -> " & Render (Doc));
   Put_Line ("equal to branch state: " & Boolean'Image (Doc.Lines.Next = null)
             & " saved still " & Count (Saved.Lines)'Image & " lines");
   --  Keep only the oldest snapshot
   if Undo /= null then
      declare
         Oldest : Stack := Undo;
      begin
         while Oldest.Below /= null loop
            Oldest := Oldest.Below;
         end loop;
         Undo := Oldest;
      end;
   end if;
   Put_Line ("trimmed undo depth" & Depth (Undo)'Image & " label " & Undo.Label);
end Opt_Corpus2_D41_Undo;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: v 1 [first line][second line][third line]
--  OUTPUT: v 2 [first line][inserted][second line][third line]
--  OUTPUT: v 3 [first line][third line] clip 2
--  OUTPUT: v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: v 5 [INSERTED][second line][first line][THIRD LINE] clip 2
--  OUTPUT: saved unchanged: v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: undo depth 5
--  OUTPUT: undo -> v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: undo -> v 3 [first line][third line] clip 2
--  OUTPUT: undo -> v 2 [first line][inserted][second line][third line]
--  OUTPUT: redo -> v 3 [first line][third line] clip 2
--  OUTPUT: branch -> v 4 [first line] clip 2 redo empty TRUE
--  OUTPUT: all undone -> v 0  redo depth 4
--  OUTPUT: all redone -> v 4 [first line] clip 2
--  OUTPUT: equal to branch state: TRUE saved still  4 lines
--  OUTPUT: trimmed undo depth 1 label init        

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: v 1 [first line][second line][third line]
--  OUTPUT: v 2 [first line][inserted][second line][third line]
--  OUTPUT: v 3 [first line][third line] clip 2
--  OUTPUT: v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: v 5 [INSERTED][second line][first line][THIRD LINE] clip 2
--  OUTPUT: saved unchanged: v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: undo depth 5
--  OUTPUT: undo -> v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: undo -> v 3 [first line][third line] clip 2
--  OUTPUT: undo -> v 2 [first line][inserted][second line][third line]
--  OUTPUT: redo -> v 3 [first line][third line] clip 2
--  OUTPUT: branch -> v 4 [first line] clip 2 redo empty TRUE
--  OUTPUT: all undone -> v 0  redo depth 4
--  OUTPUT: all redone -> v 4 [first line] clip 2
--  OUTPUT: equal to branch state: TRUE saved still  4 lines
--  OUTPUT: trimmed undo depth 1 label init        

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: v 1 [first line][second line][third line]
--  OUTPUT: v 2 [first line][inserted][second line][third line]
--  OUTPUT: v 3 [first line][third line] clip 2
--  OUTPUT: v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: v 5 [INSERTED][second line][first line][THIRD LINE] clip 2
--  OUTPUT: saved unchanged: v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: undo depth 5
--  OUTPUT: undo -> v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: undo -> v 3 [first line][third line] clip 2
--  OUTPUT: undo -> v 2 [first line][inserted][second line][third line]
--  OUTPUT: redo -> v 3 [first line][third line] clip 2
--  OUTPUT: branch -> v 4 [first line] clip 2 redo empty TRUE
--  OUTPUT: all undone -> v 0  redo depth 4
--  OUTPUT: all redone -> v 4 [first line] clip 2
--  OUTPUT: equal to branch state: TRUE saved still  4 lines
--  OUTPUT: trimmed undo depth 1 label init        

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: v 1 [first line][second line][third line]
--  OUTPUT: v 2 [first line][inserted][second line][third line]
--  OUTPUT: v 3 [first line][third line] clip 2
--  OUTPUT: v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: v 5 [INSERTED][second line][first line][THIRD LINE] clip 2
--  OUTPUT: saved unchanged: v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: undo depth 5
--  OUTPUT: undo -> v 4 [inserted][second line][first line][third line] clip 2
--  OUTPUT: undo -> v 3 [first line][third line] clip 2
--  OUTPUT: undo -> v 2 [first line][inserted][second line][third line]
--  OUTPUT: redo -> v 3 [first line][third line] clip 2
--  OUTPUT: branch -> v 4 [first line] clip 2 redo empty TRUE
--  OUTPUT: all undone -> v 0  redo depth 4
--  OUTPUT: all redone -> v 4 [first line] clip 2
--  OUTPUT: equal to branch state: TRUE saved still  4 lines
--  OUTPUT: trimmed undo depth 1 label init        
