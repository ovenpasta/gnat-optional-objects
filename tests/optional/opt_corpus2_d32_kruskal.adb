--  Corpus 2 (tools/review7/c/src/d32_kruskal.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  SWITCHES: -gnatwJ
--  Union-find over an array of optional set records (slots are created
--  lazily, each root keeps an optional member list), Kruskal's minimum
--  spanning tree with the edges kept in an optional sorted list, and a
--  component report built by walking the member lists. Merging two sets
--  appends the smaller member list to the larger one and clears the
--  absorbed one.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D32_Kruskal is

   N : constant := 40;
   subtype Vertex is Positive range 1 .. N;

   type Member is record
      V    : Vertex;
      Next : null or Member;
   end record;

   type Set_Info is record
      Parent  : Vertex;
      Rank    : Natural := 0;
      Size    : Positive := 1;
      Members : null or Member;
   end record;

   type Forest is array (Vertex) of null or Set_Info;

   procedure Make (F : in out Forest; V : Vertex) is
   begin
      if F (V) = null then
         F (V) := Set_Info'(Parent => V, Rank => 0, Size => 1,
                            Members => Member'(V, null));
      end if;
   end Make;

   function Find (F : in out Forest; V : Vertex) return Vertex is
      Root : Vertex := V;
      Cur  : Vertex := V;
      Next : Vertex;
   begin
      Make (F, V);
      while F (Root).Parent /= Root loop
         Root := F (Root).Parent;
      end loop;
      --  path compression
      while F (Cur).Parent /= Root loop
         Next := F (Cur).Parent;
         F (Cur).Parent := Root;
         Cur := Next;
      end loop;
      return Root;
   end Find;

   procedure Append (L : in out null or Member; Tail : null or Member) is
   begin
      if L = null then
         L := Tail;
      else
         Append (L.Next, Tail);
      end if;
   end Append;

   function Union (F : in out Forest; A, B : Vertex) return Boolean is
      RA : Vertex := Find (F, A);
      RB : Vertex := Find (F, B);
      T  : Vertex;
   begin
      if RA = RB then
         return False;
      end if;
      if F (RA).Rank < F (RB).Rank then
         T := RA; RA := RB; RB := T;
      end if;
      F (RB).Parent := RA;
      if F (RA).Rank = F (RB).Rank then
         F (RA).Rank := F (RA).Rank + 1;
      end if;
      F (RA).Size := F (RA).Size + F (RB).Size;
      Append (F (RA).Members, F (RB).Members);
      F (RB).Members := null;
      return True;
   end Union;

   type Edge is record
      A, B   : Vertex;
      Weight : Natural;
      Next   : null or Edge;
   end record;
   subtype Edge_List is null or Edge;

   procedure Insert_Sorted (L : in out Edge_List; A, B : Vertex; W : Natural) is
   begin
      if L = null or else W < L.Weight then
         L := Edge'(A, B, W, L);
      else
         Insert_Sorted (L.Next, A, B, W);
      end if;
   end Insert_Sorted;

   function Length (L : Edge_List) return Natural is
     (if L = null then 0 else 1 + Length (L.Next));

   function Total (L : Edge_List) return Natural is
     (if L = null then 0 else L.Weight + Total (L.Next));

   procedure Reverse_List (L : in out Edge_List) is
      Result : Edge_List;
      Cell   : Edge_List;
   begin
      while L /= null loop
         Cell := L;
         L := L.Next;
         Cell.Next := Result;
         Result := Cell;
      end loop;
      L := Result;
   end Reverse_List;

   Edges, Tree : Edge_List;
   F           : Forest;
   Cur         : Edge_List;
   Used        : Natural := 0;
   Components  : Natural := 0;
begin
   for A in Vertex loop
      for D in 1 .. 4 loop
         declare
            B : constant Integer := A + D * 3;
         begin
            if B <= N and then (A + B) mod 5 /= 0 then
               Insert_Sorted (Edges, A, B, (A * 7 + B * 13) mod 29 + 1);
            end if;
         end;
      end loop;
   end loop;
   Put_Line ("edges" & Length (Edges)'Image & " total weight" & Total (Edges)'Image);

   Cur := Edges;
   while Cur /= null loop
      if Union (F, Cur.A, Cur.B) then
         Insert_Sorted (Tree, Cur.A, Cur.B, Cur.Weight);
         Used := Used + 1;
      end if;
      Cur := Cur.Next;
   end loop;
   Put_Line ("mst edges" & Used'Image & " weight" & Total (Tree)'Image);

   for V in Vertex loop
      if Find (F, V) = V then
         Components := Components + 1;
         declare
            M     : null or Member := F (V).Members;
            Count : Natural := 0;
            Ok    : Boolean := True;
         begin
            while M /= null loop
               Count := Count + 1;
               Ok := Ok and then Find (F, M.V) = V;
               M := M.Next;
            end loop;
            Put_Line ("  root" & V'Image & " size" & F (V).Size'Image
                      & " listed" & Count'Image & " consistent " & Ok'Image);
         end;
      else
         if F (V).Members /= null then
            Put_Line ("  non-root with members:" & V'Image);
         end if;
      end if;
   end loop;
   Put_Line ("components" & Components'Image);

   Reverse_List (Tree);
   Put ("heaviest mst edges:");
   Cur := Tree;
   for I in 1 .. 5 loop
      exit when Cur = null;
      Put (" " & Cur.A'Image & "-" & Cur.B'Image & ":" & Cur.Weight'Image);
      Cur := Cur.Next;
   end loop;
   New_Line;

   --  Reset part of the forest and rebuild with a sub-range only
   for V in Vertex range 1 .. 20 loop
      F (V) := null;
   end loop;
   for V in Vertex range 21 .. N loop
      F (V) := null;
   end loop;
   declare
      Joined : Natural := 0;
   begin
      for V in Vertex range 2 .. 20 loop
         if Union (F, V - 1, V) then
            Joined := Joined + 1;
         end if;
      end loop;
      Put_Line ("rebuilt chain joins" & Joined'Image & " size of root"
                & F (Find (F, 7)).Size'Image);
   end;
   Edges := null;
   Tree := null;
end Opt_Corpus2_D32_Kruskal;


--  TEST: run -gnatX0 -gnatwJ
--  VALGRIND
--  OUTPUT: edges 104 total weight 1551
--  OUTPUT: mst edges 37 weight 216
--  OUTPUT:   root 4 size 14 listed 14 consistent TRUE
--  OUTPUT:   root 14 size 13 listed 13 consistent TRUE
--  OUTPUT:   root 15 size 13 listed 13 consistent TRUE
--  OUTPUT: components 3
--  OUTPUT: heaviest mst edges:  3- 6: 13  2- 11: 13  15- 24: 12  12- 21: 10  25- 34: 9
--  OUTPUT: rebuilt chain joins 19 size of root 20

--  TEST: run -gnatX0 -O2 -gnatwJ
--  VALGRIND
--  OUTPUT: edges 104 total weight 1551
--  OUTPUT: mst edges 37 weight 216
--  OUTPUT:   root 4 size 14 listed 14 consistent TRUE
--  OUTPUT:   root 14 size 13 listed 13 consistent TRUE
--  OUTPUT:   root 15 size 13 listed 13 consistent TRUE
--  OUTPUT: components 3
--  OUTPUT: heaviest mst edges:  3- 6: 13  2- 11: 13  15- 24: 12  12- 21: 10  25- 34: 9
--  OUTPUT: rebuilt chain joins 19 size of root 20

--  TEST: run -gnatX0 -gnatp -gnatwJ
--  OUTPUT: edges 104 total weight 1551
--  OUTPUT: mst edges 37 weight 216
--  OUTPUT:   root 4 size 14 listed 14 consistent TRUE
--  OUTPUT:   root 14 size 13 listed 13 consistent TRUE
--  OUTPUT:   root 15 size 13 listed 13 consistent TRUE
--  OUTPUT: components 3
--  OUTPUT: heaviest mst edges:  3- 6: 13  2- 11: 13  15- 24: 12  12- 21: 10  25- 34: 9
--  OUTPUT: rebuilt chain joins 19 size of root 20

--  TEST: run -gnatX0 -gnatp -O2 -gnatwJ
--  OUTPUT: edges 104 total weight 1551
--  OUTPUT: mst edges 37 weight 216
--  OUTPUT:   root 4 size 14 listed 14 consistent TRUE
--  OUTPUT:   root 14 size 13 listed 13 consistent TRUE
--  OUTPUT:   root 15 size 13 listed 13 consistent TRUE
--  OUTPUT: components 3
--  OUTPUT: heaviest mst edges:  3- 6: 13  2- 11: 13  15- 24: 12  12- 21: 10  25- 34: 9
--  OUTPUT: rebuilt chain joins 19 size of root 20
