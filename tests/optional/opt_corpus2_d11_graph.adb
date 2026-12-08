--  Corpus 2 (tools/review7/c/src/d11_graph.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Directed weighted graph stored as an array of optional vertices (index
--  is the vertex id; null = deleted vertex). Each vertex owns an optional
--  edge list. BFS levels, Dijkstra, Kahn topological sort, vertex removal
--  (which also prunes incoming edges), transposition into a second graph,
--  and strongly connected component count via two DFS passes.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D11_Graph is

   N : constant := 12;
   subtype Id is Positive range 1 .. N;

   type Edge is record
      To     : Id;
      Weight : Natural;
      Next   : null or Edge;
   end record;
   subtype Edge_List is null or Edge;

   type Vertex is record
      Label  : Character;
      Edges  : Edge_List;
      Out_Deg : Natural := 0;
   end record;

   type Slot_Array is array (Id) of null or Vertex;
   type Graph is record
      Slots : Slot_Array;
      Edge_Count : Natural := 0;
   end record;

   G : Graph;

   procedure Add_Vertex (Gr : in out Graph; V : Id; L : Character) is
   begin
      Gr.Slots (V) := Vertex'(Label => L, Edges => null, Out_Deg => 0);
   end Add_Vertex;

   procedure Push_Edge (L : in out Edge_List; To : Id; W : Natural) is
   begin
      if L = null or else L.To > To then
         L := Edge'(To, W, L);
      elsif L.To = To then
         L.Weight := Natural'Min (L.Weight, W);
      else
         Push_Edge (L.Next, To, W);
      end if;
   end Push_Edge;

   procedure Add_Edge (Gr : in out Graph; From, To : Id; W : Natural) is
   begin
      if Gr.Slots (From) /= null and then Gr.Slots (To) /= null then
         Push_Edge (Gr.Slots (From).Edges, To, W);
         Gr.Slots (From).Out_Deg := Gr.Slots (From).Out_Deg + 1;
         Gr.Edge_Count := Gr.Edge_Count + 1;
      end if;
   end Add_Edge;

   procedure Remove_Edges_To (L : in out Edge_List; To : Id; Removed : in out Natural) is
   begin
      if L = null then
         return;
      elsif L.To = To then
         L := L.Next;
         Removed := Removed + 1;
         Remove_Edges_To (L, To, Removed);
      else
         Remove_Edges_To (L.Next, To, Removed);
      end if;
   end Remove_Edges_To;

   procedure Remove_Vertex (Gr : in out Graph; V : Id) is
      Removed : Natural := 0;
   begin
      if Gr.Slots (V) = null then
         return;
      end if;
      Gr.Edge_Count := Gr.Edge_Count - Gr.Slots (V).Out_Deg;
      Gr.Slots (V) := null;
      for S of Gr.Slots loop
         if S /= null then
            Removed := 0;
            Remove_Edges_To (S.Edges, V, Removed);
            S.Out_Deg := S.Out_Deg - Removed;
            Gr.Edge_Count := Gr.Edge_Count - Removed;
         end if;
      end loop;
   end Remove_Vertex;

   type Dist_Array is array (Id) of Natural;
   Inf : constant Natural := Natural'Last;

   function BFS_Levels (Gr : Graph; Src : Id) return Dist_Array is
      D     : Dist_Array := (others => Inf);
      Queue : array (1 .. N) of Id;
      Head, Tail : Natural := 0;
   begin
      D (Src) := 0;
      Tail := 1;
      Queue (1) := Src;
      while Head < Tail loop
         Head := Head + 1;
         declare
            U : constant Id := Queue (Head);
            E : Edge_List := Gr.Slots (U).Edges;
         begin
            while E /= null loop
               if D (E.To) = Inf then
                  D (E.To) := D (U) + 1;
                  Tail := Tail + 1;
                  Queue (Tail) := E.To;
               end if;
               E := E.Next;
            end loop;
         end;
      end loop;
      return D;
   end BFS_Levels;

   function Dijkstra (Gr : Graph; Src : Id) return Dist_Array is
      D    : Dist_Array := (others => Inf);
      Done : array (Id) of Boolean := (others => False);
   begin
      D (Src) := 0;
      loop
         declare
            Best : Natural := 0;
         begin
            for V in Id loop
               if not Done (V) and then Gr.Slots (V) /= null and then D (V) /= Inf
                 and then (Best = 0 or else D (V) < D (Best))
               then
                  Best := V;
               end if;
            end loop;
            exit when Best = 0;
            Done (Best) := True;
            declare
               E : Edge_List := Gr.Slots (Best).Edges;
            begin
               while E /= null loop
                  if D (Best) + E.Weight < D (E.To) then
                     D (E.To) := D (Best) + E.Weight;
                  end if;
                  E := E.Next;
               end loop;
            end;
         end;
      end loop;
      return D;
   end Dijkstra;

   procedure Topo (Gr : Graph; Ok : out Boolean) is
      In_Deg : array (Id) of Natural := (others => 0);
      Placed : Natural := 0;
      Live   : Natural := 0;
      Progress : Boolean := True;
      Used   : array (Id) of Boolean := (others => False);
   begin
      for V in Id loop
         if Gr.Slots (V) /= null then
            Live := Live + 1;
            declare
               E : Edge_List := Gr.Slots (V).Edges;
            begin
               while E /= null loop
                  In_Deg (E.To) := In_Deg (E.To) + 1;
                  E := E.Next;
               end loop;
            end;
         end if;
      end loop;
      Put ("topo:");
      while Progress loop
         Progress := False;
         for V in Id loop
            if Gr.Slots (V) /= null and then not Used (V) and then In_Deg (V) = 0 then
               Used (V) := True;
               Progress := True;
               Placed := Placed + 1;
               Put (" " & Gr.Slots (V).Label);
               declare
                  E : Edge_List := Gr.Slots (V).Edges;
               begin
                  while E /= null loop
                     In_Deg (E.To) := In_Deg (E.To) - 1;
                     E := E.Next;
                  end loop;
               end;
            end if;
         end loop;
      end loop;
      New_Line;
      Ok := Placed = Live;
   end Topo;

   function Transpose (Gr : Graph) return Graph is
      T : Graph;
   begin
      for V in Id loop
         if Gr.Slots (V) /= null then
            Add_Vertex (T, V, Gr.Slots (V).Label);
         end if;
      end loop;
      for V in Id loop
         if Gr.Slots (V) /= null then
            declare
               E : Edge_List := Gr.Slots (V).Edges;
            begin
               while E /= null loop
                  Add_Edge (T, E.To, V, E.Weight);
                  E := E.Next;
               end loop;
            end;
         end if;
      end loop;
      return T;
   end Transpose;

   type Id_Array is array (1 .. N) of Id;

   function SCC_Count (Gr : Graph) return Natural is
      Seen  : array (Id) of Boolean := (others => False);
      Order : Id_Array;
      Last  : Natural := 0;
      T     : constant Graph := Transpose (Gr);
      Count : Natural := 0;

      procedure DFS1 (V : Id) is
         E : Edge_List := Gr.Slots (V).Edges;
      begin
         Seen (V) := True;
         while E /= null loop
            if not Seen (E.To) then
               DFS1 (E.To);
            end if;
            E := E.Next;
         end loop;
         Last := Last + 1;
         Order (Last) := V;
      end DFS1;

      procedure DFS2 (V : Id) is
         E : Edge_List := T.Slots (V).Edges;
      begin
         Seen (V) := True;
         while E /= null loop
            if not Seen (E.To) then
               DFS2 (E.To);
            end if;
            E := E.Next;
         end loop;
      end DFS2;
   begin
      for V in Id loop
         if Gr.Slots (V) /= null and then not Seen (V) then
            DFS1 (V);
         end if;
      end loop;
      Seen := (others => False);
      for I in reverse 1 .. Last loop
         if not Seen (Order (I)) then
            Count := Count + 1;
            DFS2 (Order (I));
         end if;
      end loop;
      return Count;
   end SCC_Count;

   procedure Show (D : Dist_Array; Title : String) is
   begin
      Put (Title & ":");
      for V in Id loop
         if G.Slots (V) /= null then
            Put (" " & G.Slots (V).Label & "=" & (if D (V) = Inf then "inf" else D (V)'Image));
         end if;
      end loop;
      New_Line;
   end Show;

   Ok : Boolean;
begin
   for V in Id loop
      Add_Vertex (G, V, Character'Val (Character'Pos ('A') + V - 1));
   end loop;
   for V in 1 .. N - 1 loop
      Add_Edge (G, V, V + 1, 3);
      if V + 3 <= N then
         Add_Edge (G, V, V + 3, 7);
      end if;
   end loop;
   Add_Edge (G, 1, 5, 2);
   Add_Edge (G, 1, 5, 9);   --  keeps the minimum weight
   Put_Line ("edges" & G.Edge_Count'Image);
   Show (BFS_Levels (G, 1), "bfs");
   Show (Dijkstra (G, 1), "dij");
   Topo (G, Ok);
   Put_Line ("dag " & Ok'Image & " scc" & SCC_Count (G)'Image);

   Add_Edge (G, 9, 4, 1);    --  cycle 4 -> 5 .. 9 -> 4
   Add_Edge (G, 12, 1, 1);
   Topo (G, Ok);
   Put_Line ("dag " & Ok'Image & " scc" & SCC_Count (G)'Image);
   Remove_Vertex (G, 5);
   Remove_Vertex (G, 12);
   Remove_Vertex (G, 12);
   Put_Line ("after removal edges" & G.Edge_Count'Image & " scc" & SCC_Count (G)'Image);
   Show (Dijkstra (G, 1), "dij");
   declare
      T : constant Graph := Transpose (G);
   begin
      Show (BFS_Levels (T, 9), "bfs in transpose from I");
      G.Slots (2) := T.Slots (2);
      G.Slots (3).Edges := T.Slots (3).Edges;
   end;
   Show (Dijkstra (G, 1), "dij mixed");
   G := (Slots => (others => null), Edge_Count => 0);
end Opt_Corpus2_D11_Graph;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: edges 22
--  OUTPUT: bfs: A= 0 B= 1 C= 2 D= 1 E= 1 F= 2 G= 2 H= 2 I= 3 J= 3 K= 3 L= 4
--  OUTPUT: dij: A= 0 B= 3 C= 6 D= 7 E= 2 F= 5 G= 8 H= 9 I= 12 J= 15 K= 16 L= 19
--  OUTPUT: topo: A B C D E F G H I J K L
--  OUTPUT: dag TRUE scc 12
--  OUTPUT: topo:
--  OUTPUT: dag FALSE scc 1
--  OUTPUT: after removal edges 16 scc 7
--  OUTPUT: dij: A= 0 B= 3 C= 6 D= 7 F= 13 G= 14 H= 17 I= 20 J= 21 K= 24
--  OUTPUT: bfs in transpose from I: A= 4 B= 3 C= 2 D= 3 F= 1 G= 2 H= 1 I= 0 J=inf K=inf
--  OUTPUT: dij mixed: A= 0 B= 3 C=inf D= 7 F=inf G= 14 H= 17 I= 20 J= 21 K= 24

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: edges 22
--  OUTPUT: bfs: A= 0 B= 1 C= 2 D= 1 E= 1 F= 2 G= 2 H= 2 I= 3 J= 3 K= 3 L= 4
--  OUTPUT: dij: A= 0 B= 3 C= 6 D= 7 E= 2 F= 5 G= 8 H= 9 I= 12 J= 15 K= 16 L= 19
--  OUTPUT: topo: A B C D E F G H I J K L
--  OUTPUT: dag TRUE scc 12
--  OUTPUT: topo:
--  OUTPUT: dag FALSE scc 1
--  OUTPUT: after removal edges 16 scc 7
--  OUTPUT: dij: A= 0 B= 3 C= 6 D= 7 F= 13 G= 14 H= 17 I= 20 J= 21 K= 24
--  OUTPUT: bfs in transpose from I: A= 4 B= 3 C= 2 D= 3 F= 1 G= 2 H= 1 I= 0 J=inf K=inf
--  OUTPUT: dij mixed: A= 0 B= 3 C=inf D= 7 F=inf G= 14 H= 17 I= 20 J= 21 K= 24

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: edges 22
--  OUTPUT: bfs: A= 0 B= 1 C= 2 D= 1 E= 1 F= 2 G= 2 H= 2 I= 3 J= 3 K= 3 L= 4
--  OUTPUT: dij: A= 0 B= 3 C= 6 D= 7 E= 2 F= 5 G= 8 H= 9 I= 12 J= 15 K= 16 L= 19
--  OUTPUT: topo: A B C D E F G H I J K L
--  OUTPUT: dag TRUE scc 12
--  OUTPUT: topo:
--  OUTPUT: dag FALSE scc 1
--  OUTPUT: after removal edges 16 scc 7
--  OUTPUT: dij: A= 0 B= 3 C= 6 D= 7 F= 13 G= 14 H= 17 I= 20 J= 21 K= 24
--  OUTPUT: bfs in transpose from I: A= 4 B= 3 C= 2 D= 3 F= 1 G= 2 H= 1 I= 0 J=inf K=inf
--  OUTPUT: dij mixed: A= 0 B= 3 C=inf D= 7 F=inf G= 14 H= 17 I= 20 J= 21 K= 24

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: edges 22
--  OUTPUT: bfs: A= 0 B= 1 C= 2 D= 1 E= 1 F= 2 G= 2 H= 2 I= 3 J= 3 K= 3 L= 4
--  OUTPUT: dij: A= 0 B= 3 C= 6 D= 7 E= 2 F= 5 G= 8 H= 9 I= 12 J= 15 K= 16 L= 19
--  OUTPUT: topo: A B C D E F G H I J K L
--  OUTPUT: dag TRUE scc 12
--  OUTPUT: topo:
--  OUTPUT: dag FALSE scc 1
--  OUTPUT: after removal edges 16 scc 7
--  OUTPUT: dij: A= 0 B= 3 C= 6 D= 7 F= 13 G= 14 H= 17 I= 20 J= 21 K= 24
--  OUTPUT: bfs in transpose from I: A= 4 B= 3 C= 2 D= 3 F= 1 G= 2 H= 1 I= 0 J=inf K=inf
--  OUTPUT: dij mixed: A= 0 B= 3 C=inf D= 7 F=inf G= 14 H= 17 I= 20 J= 21 K= 24
