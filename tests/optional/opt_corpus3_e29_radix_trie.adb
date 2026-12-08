--  Review 8 corpus program (tools/review8/c/src/e29_radix_trie.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Radix (compressed prefix) tree mapping lower-case words to counts.
--  Each node owns an edge label and an array of optional children indexed
--  by the first letter of the child's label. Insertion splits edges,
--  deletion prunes and merges single-child nodes, and there are lookups,
--  prefix listings, statistics and a copy/compare check.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E29_Radix_Trie is

   Max_Label : constant := 16;
   subtype Letter is Character range 'a' .. 'z';

   type Node;
   type Child_Array is array (Letter) of null or Node;

   type Node is record
      Label    : String (1 .. Max_Label) := (others => ' ');
      Len      : Natural := 0;
      Terminal : Boolean := False;
      Count    : Natural := 0;
      Children : Child_Array;
   end record;
   subtype Trie is null or Node;

   function Label_Of (N : Node) return String is (N.Label (1 .. N.Len));

   function Make (S : String; Terminal : Boolean; Count : Natural)
                  return Node is
      N : Node;
   begin
      N.Label (1 .. S'Length) := S;
      N.Len := S'Length;
      N.Terminal := Terminal;
      N.Count := Count;
      return N;
   end Make;

   function Common (A, B : String) return Natural is
      N : Natural := 0;
   begin
      while N < A'Length and then N < B'Length
        and then A (A'First + N) = B (B'First + N)
      loop
         N := N + 1;
      end loop;
      return N;
   end Common;

   procedure Insert (T : in out Trie; Key : String) is
   begin
      if T = null then
         T := Make (Key, True, 1);
         return;
      end if;
      declare
         C : constant Natural := Common (Label_Of (T), Key);
      begin
         if C < T.Len then
            --  split the edge at C
            declare
               Old : Node := T;
               Top : Node := Make (Key (Key'First .. Key'First + C - 1),
                                   False, 0);
            begin
               Old.Label (1 .. T.Len - C) := T.Label (C + 1 .. T.Len);
               Old.Len := T.Len - C;
               Top.Children (Old.Label (1)) := Old;
               T := Top;
            end;
         end if;
         if C = Key'Length then
            T.Terminal := True;
            T.Count := T.Count + 1;
         else
            Insert (T.Children (Key (Key'First + C)),
                    Key (Key'First + C .. Key'Last));
         end if;
      end;
   end Insert;

   function Lookup (T : Trie; Key : String) return Natural is
   begin
      if T = null or else Key'Length < T.Len
        or else Key (Key'First .. Key'First + T.Len - 1) /= Label_Of (T)
      then
         return 0;
      elsif Key'Length = T.Len then
         return (if T.Terminal then T.Count else 0);
      else
         return Lookup (T.Children (Key (Key'First + T.Len)),
                        Key (Key'First + T.Len .. Key'Last));
      end if;
   end Lookup;

   function Child_Count (N : Node) return Natural is
      C : Natural := 0;
   begin
      for L in Letter loop
         if N.Children (L) /= null then
            C := C + 1;
         end if;
      end loop;
      return C;
   end Child_Count;

   procedure Remove (T : in out Trie; Key : String; Found : out Boolean) is
   begin
      Found := False;
      if T = null or else Key'Length < T.Len
        or else Key (Key'First .. Key'First + T.Len - 1) /= Label_Of (T)
      then
         return;
      end if;
      if Key'Length = T.Len then
         if not T.Terminal then
            return;
         end if;
         Found := True;
         T.Count := T.Count - 1;
         if T.Count = 0 then
            T.Terminal := False;
         end if;
      else
         Remove (T.Children (Key (Key'First + T.Len)),
                 Key (Key'First + T.Len .. Key'Last), Found);
      end if;
      --  prune or merge
      if not T.Terminal then
         case Child_Count (T) is
            when 0 =>
               T := null;
            when 1 =>
               for L in Letter loop
                  if T.Children (L) /= null then
                     declare
                        Child : Node := T.Children (L);
                        Lbl   : constant String := Label_Of (T)
                                                   & Label_Of (Child);
                     begin
                        Child.Label (1 .. Lbl'Length) := Lbl;
                        Child.Len := Lbl'Length;
                        T := Child;
                     end;
                     exit;
                  end if;
               end loop;
            when others =>
               null;
         end case;
      end if;
   end Remove;

   procedure List (T : Trie; Prefix : String) is
   begin
      if T /= null then
         declare
            Word : constant String := Prefix & Label_Of (T);
         begin
            if T.Terminal then
               Put (" " & Word & (if T.Count > 1 then "*" & T.Count'Image
                                  else ""));
            end if;
            for L in Letter loop
               List (T.Children (L), Word);
            end loop;
         end;
      end if;
   end List;

   procedure List_Prefix (T : Trie; P : String; Acc : String := "") is
   begin
      if T = null then
         return;
      end if;
      declare
         Lbl : constant String := Label_Of (T);
         C   : constant Natural := Common (Lbl, P);
      begin
         if C = P'Length then
            --  everything below matches
            List (T, Acc);
         elsif C = Lbl'Length then
            List_Prefix (T.Children (P (P'First + C)),
                         P (P'First + C .. P'Last), Acc & Lbl);
         end if;
      end;
   end List_Prefix;

   function Nodes (T : Trie) return Natural is
      N : Natural := 0;
   begin
      if T = null then
         return 0;
      end if;
      for L in Letter loop
         N := N + Nodes (T.Children (L));
      end loop;
      return N + 1;
   end Nodes;

   function Height (T : Trie) return Natural is
      H : Natural := 0;
   begin
      if T = null then
         return 0;
      end if;
      for L in Letter loop
         H := Natural'Max (H, Height (T.Children (L)));
      end loop;
      return H + 1;
   end Height;

   procedure Dump (T : Trie; Indent : Natural := 0) is
   begin
      if T /= null then
         Put_Line ((1 .. Indent => ' ') & "'" & Label_Of (T) & "'"
                   & (if T.Terminal then " #" & T.Count'Image else ""));
         for L in Letter loop
            Dump (T.Children (L), Indent + 2);
         end loop;
      end if;
   end Dump;

   type Word_List is array (Positive range <>) of String (1 .. 10);

   function W (S : String) return String is
      R : String (1 .. 10) := (others => ' ');
   begin
      R (1 .. S'Length) := S;
      return R;
   end W;

   function Strip (S : String) return String is
      L : Natural := S'Last;
   begin
      while L >= S'First and then S (L) = ' ' loop
         L := L - 1;
      end loop;
      return S (S'First .. L);
   end Strip;

   Words : constant Word_List :=
     (W ("romane"), W ("romanus"), W ("romulus"), W ("rubens"), W ("ruber"),
      W ("rubicon"), W ("rubicundus"), W ("rom"), W ("rubens"), W ("test"),
      W ("tester"), W ("team"), W ("toast"), W ("te"), W ("romane"));

   Root : Trie := Make ("", False, 0);
   Found : Boolean;
begin
   for I in Words'Range loop
      Insert (Root, Strip (Words (I)));
   end loop;
   Put ("words:");
   List (Root, "");
   New_Line;
   Put_Line ("nodes" & Nodes (Root)'Image & " height" & Height (Root)'Image);
   Dump (Root);
   for S of Word_List'(W ("romane"), W ("roman"), W ("rubens"), W ("te"),
                       W ("tea"), W ("zebra"))
   loop
      Put_Line ("lookup " & Strip (S) & ":" & Lookup (Root, Strip (S))'Image);
   end loop;
   Put ("prefix rub:");
   List_Prefix (Root, "rub");
   New_Line;
   Put ("prefix te:");
   List_Prefix (Root, "te");
   New_Line;
   Put ("prefix roma:");
   List_Prefix (Root, "roma");
   New_Line;

   declare
      Saved : constant Trie := Root;
   begin
      for S of Word_List'(W ("romane"), W ("romane"), W ("rubicon"),
                          W ("te"), W ("nothing"), W ("rom"), W ("test"))
      loop
         Remove (Root, Strip (S), Found);
         Put_Line ("remove " & Strip (S) & ": " & Found'Image);
      end loop;
      Put ("words:");
      List (Root, "");
      New_Line;
      Put_Line ("nodes" & Nodes (Root)'Image & " height"
                & Height (Root)'Image);
      Dump (Root);
      Put_Line ("saved intact: " & Boolean'Image (Lookup (Saved, "romane") = 2)
                & " equal: " & Boolean'Image (Saved = Root));
      Root := Saved;
   end;
   Put_Line ("restored nodes" & Nodes (Root)'Image);
   for I in Words'Range loop
      Remove (Root, Strip (Words (I)), Found);
   end loop;
   Put_Line ("after removing all: nodes" & Nodes (Root)'Image
             & " null: " & Boolean'Image (Root = null));
end Opt_Corpus3_E29_Radix_Trie;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: words: rom romane* 2 romanus romulus rubens* 2 ruber rubicon rubicundus te team test tester toast
--  OUTPUT: nodes 20 height 5
--  OUTPUT: ''
--  OUTPUT:   'r'
--  OUTPUT:     'om' # 1
--  OUTPUT:       'an'
--  OUTPUT:         'e' # 2
--  OUTPUT:         'us' # 1
--  OUTPUT:       'ulus' # 1
--  OUTPUT:     'ub'
--  OUTPUT:       'e'
--  OUTPUT:         'ns' # 2
--  OUTPUT:         'r' # 1
--  OUTPUT:       'ic'
--  OUTPUT:         'on' # 1
--  OUTPUT:         'undus' # 1
--  OUTPUT:   't'
--  OUTPUT:     'e' # 1
--  OUTPUT:       'am' # 1
--  OUTPUT:       'st' # 1
--  OUTPUT:         'er' # 1
--  OUTPUT:     'oast' # 1
--  OUTPUT: lookup romane: 2
--  OUTPUT: lookup roman: 0
--  OUTPUT: lookup rubens: 2
--  OUTPUT: lookup te: 1
--  OUTPUT: lookup tea: 0
--  OUTPUT: lookup zebra: 0
--  OUTPUT: prefix rub: rubens* 2 ruber rubicon rubicundus
--  OUTPUT: prefix te: te team test tester
--  OUTPUT: prefix roma: romane* 2 romanus
--  OUTPUT: remove romane: TRUE
--  OUTPUT: remove romane: TRUE
--  OUTPUT: remove rubicon: TRUE
--  OUTPUT: remove te: TRUE
--  OUTPUT: remove nothing: FALSE
--  OUTPUT: remove rom: TRUE
--  OUTPUT: remove test: TRUE
--  OUTPUT: words: romanus romulus rubens* 2 ruber rubicundus team tester toast
--  OUTPUT: nodes 15 height 5
--  OUTPUT: ''
--  OUTPUT:   'r'
--  OUTPUT:     'om'
--  OUTPUT:       'anus' # 1
--  OUTPUT:       'ulus' # 1
--  OUTPUT:     'ub'
--  OUTPUT:       'e'
--  OUTPUT:         'ns' # 2
--  OUTPUT:         'r' # 1
--  OUTPUT:       'icundus' # 1
--  OUTPUT:   't'
--  OUTPUT:     'e'
--  OUTPUT:       'am' # 1
--  OUTPUT:       'ster' # 1
--  OUTPUT:     'oast' # 1
--  OUTPUT: saved intact: TRUE equal: FALSE
--  OUTPUT: restored nodes 20
--  OUTPUT: after removing all: nodes 0 null: TRUE

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: words: rom romane* 2 romanus romulus rubens* 2 ruber rubicon rubicundus te team test tester toast
--  OUTPUT: nodes 20 height 5
--  OUTPUT: ''
--  OUTPUT:   'r'
--  OUTPUT:     'om' # 1
--  OUTPUT:       'an'
--  OUTPUT:         'e' # 2
--  OUTPUT:         'us' # 1
--  OUTPUT:       'ulus' # 1
--  OUTPUT:     'ub'
--  OUTPUT:       'e'
--  OUTPUT:         'ns' # 2
--  OUTPUT:         'r' # 1
--  OUTPUT:       'ic'
--  OUTPUT:         'on' # 1
--  OUTPUT:         'undus' # 1
--  OUTPUT:   't'
--  OUTPUT:     'e' # 1
--  OUTPUT:       'am' # 1
--  OUTPUT:       'st' # 1
--  OUTPUT:         'er' # 1
--  OUTPUT:     'oast' # 1
--  OUTPUT: lookup romane: 2
--  OUTPUT: lookup roman: 0
--  OUTPUT: lookup rubens: 2
--  OUTPUT: lookup te: 1
--  OUTPUT: lookup tea: 0
--  OUTPUT: lookup zebra: 0
--  OUTPUT: prefix rub: rubens* 2 ruber rubicon rubicundus
--  OUTPUT: prefix te: te team test tester
--  OUTPUT: prefix roma: romane* 2 romanus
--  OUTPUT: remove romane: TRUE
--  OUTPUT: remove romane: TRUE
--  OUTPUT: remove rubicon: TRUE
--  OUTPUT: remove te: TRUE
--  OUTPUT: remove nothing: FALSE
--  OUTPUT: remove rom: TRUE
--  OUTPUT: remove test: TRUE
--  OUTPUT: words: romanus romulus rubens* 2 ruber rubicundus team tester toast
--  OUTPUT: nodes 15 height 5
--  OUTPUT: ''
--  OUTPUT:   'r'
--  OUTPUT:     'om'
--  OUTPUT:       'anus' # 1
--  OUTPUT:       'ulus' # 1
--  OUTPUT:     'ub'
--  OUTPUT:       'e'
--  OUTPUT:         'ns' # 2
--  OUTPUT:         'r' # 1
--  OUTPUT:       'icundus' # 1
--  OUTPUT:   't'
--  OUTPUT:     'e'
--  OUTPUT:       'am' # 1
--  OUTPUT:       'ster' # 1
--  OUTPUT:     'oast' # 1
--  OUTPUT: saved intact: TRUE equal: FALSE
--  OUTPUT: restored nodes 20
--  OUTPUT: after removing all: nodes 0 null: TRUE
