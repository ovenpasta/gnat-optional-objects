--  Corpus 2 (tools/review7/c/src/d05_trie.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Prefix trie over lower-case words: children in an array component of
--  optionals indexed by letter; insert / lookup / prefix counting /
--  deletion with pruning of empty branches, enumeration in lexical order,
--  longest common prefix, merge of two tries, and a copy that is edited
--  independently.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D05_Trie is

   subtype Letter is Character range 'a' .. 'z';

   type Trie_Node;
   type Child_Array is array (Letter) of null or Trie_Node;
   type Trie_Node is record
      Terminal : Boolean := False;
      Count    : Natural := 0;   --  words in this subtree
      Kids     : Child_Array;
   end record;

   subtype Trie is null or Trie_Node;

   procedure Insert (T : in out Trie; W : String) is
   begin
      if T = null then
         T := Trie_Node'(others => <>);
      end if;
      if W'Length = 0 then
         if not T.Terminal then
            T.Terminal := True;
            T.Count := T.Count + 1;
         end if;
         return;
      end if;
      declare
         Before : constant Natural :=
           (if T.Kids (W (W'First)) = null then 0
            else T.Kids (W (W'First)).Count);
      begin
         Insert (T.Kids (W (W'First)), W (W'First + 1 .. W'Last));
         T.Count := T.Count + T.Kids (W (W'First)).Count - Before;
      end;
   end Insert;

   function Find (T : Trie; P : String) return Trie is
     (if T = null then null
      elsif P'Length = 0 then T
      else Find (T.Kids (P (P'First)), P (P'First + 1 .. P'Last)));

   function Contains (T : Trie; W : String) return Boolean is
      N : constant Trie := Find (T, W);
   begin
      return N /= null and then N.Terminal;
   end Contains;

   function Prefix_Count (T : Trie; P : String) return Natural is
      N : constant Trie := Find (T, P);
   begin
      return (if N = null then 0 else N.Count);
   end Prefix_Count;

   procedure Delete (T : in out Trie; W : String; Removed : out Boolean) is
   begin
      Removed := False;
      if T = null then
         return;
      end if;
      if W'Length = 0 then
         if T.Terminal then
            T.Terminal := False;
            T.Count := T.Count - 1;
            Removed := True;
         end if;
      else
         Delete (T.Kids (W (W'First)), W (W'First + 1 .. W'Last), Removed);
         if Removed then
            T.Count := T.Count - 1;
         end if;
      end if;
      if T.Count = 0 then
         T := null;  --  prune
      end if;
   end Delete;

   procedure Enumerate (T : Trie; Prefix : String; Limit : in out Natural) is
   begin
      if T = null or else Limit = 0 then
         return;
      end if;
      if T.Terminal then
         Put (" " & Prefix);
         Limit := Limit - 1;
      end if;
      for C in Letter loop
         if T.Kids (C) /= null then
            Enumerate (T.Kids (C), Prefix & C, Limit);
         end if;
      end loop;
   end Enumerate;

   function Longest_Common_Prefix (T : Trie) return String is
      Only : Character := ' ';
      N    : Natural := 0;
   begin
      if T = null or else T.Terminal then
         return "";
      end if;
      for C in Letter loop
         if T.Kids (C) /= null then
            N := N + 1;
            Only := C;
         end if;
      end loop;
      return (if N /= 1 then "" else Only & Longest_Common_Prefix (T.Kids (Only)));
   end Longest_Common_Prefix;

   procedure Merge_Into (Dst : in out Trie; Src : Trie; Prefix : String) is
   begin
      if Src = null then
         return;
      end if;
      if Src.Terminal then
         Insert (Dst, Prefix);
      end if;
      for C in Letter loop
         Merge_Into (Dst, Src.Kids (C), Prefix & C);
      end loop;
   end Merge_Into;

   function Node_Count (T : Trie) return Natural is
      N : Natural := 0;
   begin
      if T = null then
         return 0;
      end if;
      for K of T.Kids loop
         N := N + Node_Count (K);
      end loop;
      return N + 1;
   end Node_Count;

   type Word_List is array (Positive range <>) of String (1 .. 8);
   Words : constant Word_List :=
     ("apple   ", "applet  ", "apply   ", "ape     ", "apex    ",
      "banana  ", "band    ", "bandit  ", "bane    ", "cat     ",
      "catalog ", "cater   ", "dog     ", "dogma   ", "door    ");

   function Trim (S : String) return String is
   begin
      for I in reverse S'Range loop
         if S (I) /= ' ' then
            return S (S'First .. I);
         end if;
      end loop;
      return "";
   end Trim;

   T, U, Saved : Trie;
   Ok    : Boolean;
   Lim   : Natural;
begin
   for W of Words loop
      Insert (T, Trim (W));
   end loop;
   Insert (T, "apple");
   Put_Line ("words" & T.Count'Image & " nodes" & Node_Count (T)'Image);
   Put_Line ("ap*" & Prefix_Count (T, "ap")'Image & " band*"
             & Prefix_Count (T, "band")'Image & " z*"
             & Prefix_Count (T, "z")'Image);
   Put_Line ("contains apple " & Contains (T, "apple")'Image & " app "
             & Contains (T, "app")'Image & " door " & Contains (T, "door")'Image);
   Lim := 100;
   Put ("all:"); Enumerate (T, "", Lim); New_Line;
   Put_Line ("lcp of ap: '" & Longest_Common_Prefix (Find (T, "ap")) & "'"
             & " lcp of do: '" & Longest_Common_Prefix (Find (T, "do")) & "'");

   Saved := T;
   for W of Words (1 .. 7) loop
      Delete (T, Trim (W), Ok);
      if not Ok then
         Put_Line ("delete failed " & W);
      end if;
   end loop;
   Delete (T, "nothing", Ok);
   Put_Line ("not deleted: " & Boolean'Image (not Ok));
   Lim := 100;
   Put ("left:"); Enumerate (T, "", Lim); New_Line;
   Put_Line ("words" & T.Count'Image & " nodes" & Node_Count (T)'Image
             & " saved words" & Saved.Count'Image);

   Insert (U, "zebra");
   Insert (U, "zeal");
   Insert (U, "apple");
   Merge_Into (U, Saved.Kids ('b'), "b");
   Merge_Into (T, U, "");
   Lim := 6;
   Put ("merged (first 6):"); Enumerate (T, "", Lim); New_Line;
   Put_Line ("merged words" & T.Count'Image & " ze*" & Prefix_Count (T, "ze")'Image);

   T.Kids ('a') := Saved.Kids ('a');
   T.Count := 0;
   for C in Letter loop
      if T.Kids (C) /= null then
         T.Count := T.Count + T.Kids (C).Count;
      end if;
   end loop;
   Put_Line ("grafted words" & T.Count'Image & " ap*" & Prefix_Count (T, "ap")'Image);
   Saved := null;
   for W of Words loop
      Delete (T, Trim (W), Ok);
   end loop;
   Delete (T, "zebra", Ok);
   Delete (T, "zeal", Ok);
   Put_Line ("final empty " & Boolean'Image (T = null));
end Opt_Corpus2_D05_Trie;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: words 15 nodes 36
--  OUTPUT: ap* 5 band* 2 z* 0
--  OUTPUT: contains apple TRUE app FALSE door TRUE
--  OUTPUT: all: ape apex apple applet apply banana band bandit bane cat catalog cater dog dogma door
--  OUTPUT: lcp of ap: '' lcp of do: ''
--  OUTPUT: not deleted: TRUE
--  OUTPUT: left: bandit bane cat catalog cater dog dogma door
--  OUTPUT: words 8 nodes 24 saved words 15
--  OUTPUT: merged (first 6): apple banana band bandit bane cat
--  OUTPUT: merged words 13 ze* 2
--  OUTPUT: grafted words 17 ap* 5
--  OUTPUT: final empty TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: words 15 nodes 36
--  OUTPUT: ap* 5 band* 2 z* 0
--  OUTPUT: contains apple TRUE app FALSE door TRUE
--  OUTPUT: all: ape apex apple applet apply banana band bandit bane cat catalog cater dog dogma door
--  OUTPUT: lcp of ap: '' lcp of do: ''
--  OUTPUT: not deleted: TRUE
--  OUTPUT: left: bandit bane cat catalog cater dog dogma door
--  OUTPUT: words 8 nodes 24 saved words 15
--  OUTPUT: merged (first 6): apple banana band bandit bane cat
--  OUTPUT: merged words 13 ze* 2
--  OUTPUT: grafted words 17 ap* 5
--  OUTPUT: final empty TRUE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: words 15 nodes 36
--  OUTPUT: ap* 5 band* 2 z* 0
--  OUTPUT: contains apple TRUE app FALSE door TRUE
--  OUTPUT: all: ape apex apple applet apply banana band bandit bane cat catalog cater dog dogma door
--  OUTPUT: lcp of ap: '' lcp of do: ''
--  OUTPUT: not deleted: TRUE
--  OUTPUT: left: bandit bane cat catalog cater dog dogma door
--  OUTPUT: words 8 nodes 24 saved words 15
--  OUTPUT: merged (first 6): apple banana band bandit bane cat
--  OUTPUT: merged words 13 ze* 2
--  OUTPUT: grafted words 17 ap* 5
--  OUTPUT: final empty TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: words 15 nodes 36
--  OUTPUT: ap* 5 band* 2 z* 0
--  OUTPUT: contains apple TRUE app FALSE door TRUE
--  OUTPUT: all: ape apex apple applet apply banana band bandit bane cat catalog cater dog dogma door
--  OUTPUT: lcp of ap: '' lcp of do: ''
--  OUTPUT: not deleted: TRUE
--  OUTPUT: left: bandit bane cat catalog cater dog dogma door
--  OUTPUT: words 8 nodes 24 saved words 15
--  OUTPUT: merged (first 6): apple banana band bandit bane cat
--  OUTPUT: merged words 13 ze* 2
--  OUTPUT: grafted words 17 ap* 5
--  OUTPUT: final empty TRUE
