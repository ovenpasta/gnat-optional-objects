--  Review 8 corpus program (tools/review8/c/src/e04_graph.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Graph algorithms over an array of optional vertex records linked by
--  indices: each vertex owns an optional, sorted list of outgoing edges.
--  BFS, recursive DFS with discovery/finish times, Dijkstra, Kahn's
--  topological sort, Tarjan's strongly connected components, Prim's
--  minimum spanning tree on the undirected closure, transpose, Euler
--  circuit by Hierholzer (consuming a copy of the graph), and deletion of
--  edges and vertices.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E04_Graph is

   Max_V : constant := 12;
   subtype Vertex_Id is Positive range 1 .. Max_V;
   Infinity : constant Natural := Natural'Last;

   type Edge is record
      To     : Vertex_Id;
      Weight : Natural;
      Next   : null or Edge;
   end record;
   subtype Edge_List is null or Edge;

   type Vertex is record
      Label : Character;
      Edges : Edge_List;
      Out_D : Natural := 0;
   end record;

   type Graph is array (Vertex_Id) of null or Vertex;

   type Id_Array is array (Vertex_Id) of Natural;
   type Flag_Array is array (Vertex_Id) of Boolean;

   G : Graph;

   function Name (V : Vertex_Id) return Character is
     (if G (V) = null then '?' else G (V).Label);

   procedure Add_Vertex (Gr : in out Graph; V : Vertex_Id; L : Character) is
   begin
      Gr (V) := Vertex'(Label => L, Edges => null, Out_D => 0);
   end Add_Vertex;

   procedure Insert_Edge (L : in out Edge_List; To : Vertex_Id;
                          W : Natural; Added : out Boolean) is
   begin
      if L = null or else To < L.To then
         L := Edge'(To => To, Weight => W, Next => L);
         Added := True;
      elsif To = L.To then
         L.Weight := Natural'Min (L.Weight, W);
         Added := False;
      else
         Insert_Edge (L.Next, To, W, Added);
      end if;
   end Insert_Edge;

   procedure Add_Edge (Gr : in out Graph; From, To : Vertex_Id; W : Natural)
   is
      Added : Boolean;
   begin
      Insert_Edge (Gr (From).Edges, To, W, Added);
      if Added then
         Gr (From).Out_D := Gr (From).Out_D + 1;
      end if;
   end Add_Edge;

   procedure Remove_From (L : in out Edge_List; To : Vertex_Id;
                          Removed : in out Natural) is
   begin
      if L /= null then
         if L.To = To then
            L := L.Next;
            Removed := Removed + 1;
            Remove_From (L, To, Removed);
         else
            Remove_From (L.Next, To, Removed);
         end if;
      end if;
   end Remove_From;

   procedure Remove_Edge (Gr : in out Graph; From, To : Vertex_Id) is
      N : Natural := 0;
   begin
      Remove_From (Gr (From).Edges, To, N);
      Gr (From).Out_D := Gr (From).Out_D - N;
   end Remove_Edge;

   procedure Remove_Vertex (Gr : in out Graph; V : Vertex_Id) is
   begin
      Gr (V) := null;
      for U in Gr'Range loop
         if Gr (U) /= null then
            Remove_Edge (Gr, U, V);
         end if;
      end loop;
   end Remove_Vertex;

   procedure Print (Gr : Graph; Title : String) is
      E : Edge_List;
   begin
      Put_Line (Title & ":");
      for V in Gr'Range loop
         if Gr (V) /= null then
            Put ("  " & Gr (V).Label & " ->");
            E := Gr (V).Edges;
            while E /= null loop
               Put (" " & Gr (E.To).Label & "(" & Integer'Image (E.Weight)
                    (2 .. Integer'Image (E.Weight)'Last) & ")");
               E := E.Next;
            end loop;
            New_Line;
         end if;
      end loop;
   end Print;

   ---------
   -- BFS --
   ---------

   procedure BFS (Start : Vertex_Id) is
      Queue : array (1 .. Max_V) of Vertex_Id;
      Head, Tail : Natural := 0;
      Dist : Id_Array := (others => Infinity);
   begin
      Put ("bfs from " & Name (Start) & ":");
      Tail := 1;
      Queue (1) := Start;
      Dist (Start) := 0;
      while Head < Tail loop
         Head := Head + 1;
         declare
            U : constant Vertex_Id := Queue (Head);
            E : Edge_List := G (U).Edges;
         begin
            Put (" " & Name (U) & Dist (U)'Image);
            while E /= null loop
               if Dist (E.To) = Infinity then
                  Dist (E.To) := Dist (U) + 1;
                  Tail := Tail + 1;
                  Queue (Tail) := E.To;
               end if;
               E := E.Next;
            end loop;
         end;
      end loop;
      New_Line;
   end BFS;

   ---------
   -- DFS --
   ---------

   Clock : Natural := 0;
   Disc, Fin : Id_Array;

   procedure DFS_Visit (U : Vertex_Id) is
      procedure Visit_All (E : Edge_List) is
      begin
         if E /= null then
            if Disc (E.To) = 0 then
               DFS_Visit (E.To);
            end if;
            Visit_All (E.Next);
         end if;
      end Visit_All;
   begin
      Clock := Clock + 1;
      Disc (U) := Clock;
      Visit_All (G (U).Edges);
      Clock := Clock + 1;
      Fin (U) := Clock;
   end DFS_Visit;

   procedure DFS is
   begin
      Clock := 0;
      Disc := (others => 0);
      Fin := (others => 0);
      for V in G'Range loop
         if G (V) /= null and then Disc (V) = 0 then
            DFS_Visit (V);
         end if;
      end loop;
      Put ("dfs:");
      for V in G'Range loop
         if G (V) /= null then
            Put (" " & Name (V) & Disc (V)'Image & "/"
                 & Fin (V)'Image (2 .. Fin (V)'Image'Last));
         end if;
      end loop;
      New_Line;
   end DFS;

   --------------
   -- Dijkstra --
   --------------

   procedure Dijkstra (Gr : Graph; Src : Vertex_Id) is
      Dist : Id_Array := (others => Infinity);
      Prev : Id_Array := (others => 0);
      Done : Flag_Array := (others => False);

      function Path (V : Vertex_Id) return String is
        (if Prev (V) = 0 then (1 => Gr (V).Label)
         else Path (Prev (V)) & Gr (V).Label);
   begin
      Dist (Src) := 0;
      loop
         declare
            Best : Natural := 0;
         begin
            for V in Gr'Range loop
               if Gr (V) /= null and then not Done (V)
                 and then Dist (V) /= Infinity
                 and then (Best = 0 or else Dist (V) < Dist (Best))
               then
                  Best := V;
               end if;
            end loop;
            exit when Best = 0;
            Done (Best) := True;
            declare
               E : Edge_List := Gr (Best).Edges;
            begin
               while E /= null loop
                  if Dist (Best) + E.Weight < Dist (E.To) then
                     Dist (E.To) := Dist (Best) + E.Weight;
                     Prev (E.To) := Best;
                  end if;
                  E := E.Next;
               end loop;
            end;
         end;
      end loop;
      Put_Line ("dijkstra from " & Gr (Src).Label & ":");
      for V in Gr'Range loop
         if Gr (V) /= null then
            if Dist (V) = Infinity then
               Put_Line ("  " & Gr (V).Label & " unreachable");
            else
               Put_Line ("  " & Gr (V).Label & Dist (V)'Image & " via "
                         & Path (V));
            end if;
         end if;
      end loop;
   end Dijkstra;

   ----------------------
   -- Topological sort --
   ----------------------

   procedure Topo_Sort (Gr : Graph) is
      In_D  : Id_Array := (others => 0);
      Ready : array (1 .. Max_V) of Vertex_Id;
      N_Ready, Emitted, Total : Natural := 0;
      E : Edge_List;
   begin
      for V in Gr'Range loop
         if Gr (V) /= null then
            Total := Total + 1;
            E := Gr (V).Edges;
            while E /= null loop
               In_D (E.To) := In_D (E.To) + 1;
               E := E.Next;
            end loop;
         end if;
      end loop;
      for V in reverse Gr'Range loop
         if Gr (V) /= null and then In_D (V) = 0 then
            N_Ready := N_Ready + 1;
            Ready (N_Ready) := V;
         end if;
      end loop;
      Put ("topological order:");
      while N_Ready > 0 loop
         declare
            U : constant Vertex_Id := Ready (N_Ready);
         begin
            N_Ready := N_Ready - 1;
            Emitted := Emitted + 1;
            Put (" " & Gr (U).Label);
            E := Gr (U).Edges;
            while E /= null loop
               In_D (E.To) := In_D (E.To) - 1;
               if In_D (E.To) = 0 then
                  N_Ready := N_Ready + 1;
                  Ready (N_Ready) := E.To;
               end if;
               E := E.Next;
            end loop;
         end;
      end loop;
      if Emitted < Total then
         Put (" (cycle:" & Natural'Image (Total - Emitted) & " left)");
      end if;
      New_Line;
   end Topo_Sort;

   ------------
   -- Tarjan --
   ------------

   procedure Tarjan is
      Index, Low : Id_Array := (others => 0);
      On_Stack   : Flag_Array := (others => False);
      Stack      : array (1 .. Max_V) of Vertex_Id;
      Sp         : Natural := 0;
      Counter    : Natural := 0;
      N_Comp     : Natural := 0;

      procedure Strong (V : Vertex_Id) is
         E : Edge_List := G (V).Edges;
      begin
         Counter := Counter + 1;
         Index (V) := Counter;
         Low (V) := Counter;
         Sp := Sp + 1;
         Stack (Sp) := V;
         On_Stack (V) := True;
         while E /= null loop
            if Index (E.To) = 0 then
               Strong (E.To);
               Low (V) := Natural'Min (Low (V), Low (E.To));
            elsif On_Stack (E.To) then
               Low (V) := Natural'Min (Low (V), Index (E.To));
            end if;
            E := E.Next;
         end loop;
         if Low (V) = Index (V) then
            N_Comp := N_Comp + 1;
            Put ("  scc" & N_Comp'Image & ":");
            loop
               declare
                  W : constant Vertex_Id := Stack (Sp);
               begin
                  Sp := Sp - 1;
                  On_Stack (W) := False;
                  Put (" " & Name (W));
                  exit when W = V;
               end;
            end loop;
            New_Line;
         end if;
      end Strong;
   begin
      Put_Line ("strongly connected components:");
      for V in G'Range loop
         if G (V) /= null and then Index (V) = 0 then
            Strong (V);
         end if;
      end loop;
   end Tarjan;

   ---------------
   -- Transpose --
   ---------------

   function Transpose (Gr : Graph) return Graph is
      R : Graph;
      E : Edge_List;
   begin
      for V in Gr'Range loop
         if Gr (V) /= null then
            Add_Vertex (R, V, Gr (V).Label);
         end if;
      end loop;
      for V in Gr'Range loop
         if Gr (V) /= null then
            E := Gr (V).Edges;
            while E /= null loop
               Add_Edge (R, E.To, V, E.Weight);
               E := E.Next;
            end loop;
         end if;
      end loop;
      return R;
   end Transpose;

   function Undirected (Gr : Graph) return Graph is
      R : Graph := Gr;
      T : constant Graph := Transpose (Gr);
      E : Edge_List;
   begin
      for V in T'Range loop
         if T (V) /= null then
            E := T (V).Edges;
            while E /= null loop
               Add_Edge (R, V, E.To, E.Weight);
               E := E.Next;
            end loop;
         end if;
      end loop;
      return R;
   end Undirected;

   ---------
   -- MST --
   ---------

   procedure Prim (Gr : Graph; Root : Vertex_Id) is
      In_Tree : Flag_Array := (others => False);
      Key     : Id_Array := (others => Infinity);
      Parent  : Id_Array := (others => 0);
      Total   : Natural := 0;
   begin
      Key (Root) := 0;
      loop
         declare
            U : Natural := 0;
         begin
            for V in Gr'Range loop
               if Gr (V) /= null and then not In_Tree (V)
                 and then Key (V) /= Infinity
                 and then (U = 0 or else Key (V) < Key (U))
               then
                  U := V;
               end if;
            end loop;
            exit when U = 0;
            In_Tree (U) := True;
            Total := Total + Key (U);
            declare
               E : Edge_List := Gr (U).Edges;
            begin
               while E /= null loop
                  if not In_Tree (E.To) and then E.Weight < Key (E.To) then
                     Key (E.To) := E.Weight;
                     Parent (E.To) := U;
                  end if;
                  E := E.Next;
               end loop;
            end;
         end;
      end loop;
      Put ("mst:");
      for V in Gr'Range loop
         if Parent (V) /= 0 then
            Put (" " & Gr (Parent (V)).Label & "-" & Gr (V).Label);
         end if;
      end loop;
      Put_Line (" total" & Total'Image);
   end Prim;

   -----------
   -- Euler --
   -----------

   procedure Euler_Circuit (Start : Vertex_Id) is
      Work  : Graph := G;
      Path  : String (1 .. 64);
      P_Len : Natural := 0;

      procedure Walk (U : Vertex_Id) is
      begin
         while Work (U).Edges /= null loop
            declare
               V : constant Vertex_Id := Work (U).Edges.To;
            begin
               Work (U).Edges := Work (U).Edges.Next;
               Work (U).Out_D := Work (U).Out_D - 1;
               Walk (V);
            end;
         end loop;
         P_Len := P_Len + 1;
         Path (P_Len) := Work (U).Label;
      end Walk;
   begin
      Walk (Start);
      Put ("euler circuit:");
      for I in reverse 1 .. P_Len loop
         Put (" " & Path (I));
      end loop;
      New_Line;
      for V in Work'Range loop
         if Work (V) /= null and then Work (V).Edges /= null then
            Put_Line ("  edges left at " & Work (V).Label);
         end if;
      end loop;
   end Euler_Circuit;

   procedure Degrees (Gr : Graph) is
   begin
      Put ("out degrees:");
      for V in Gr'Range loop
         if Gr (V) /= null then
            Put (" " & Gr (V).Label & Gr (V).Out_D'Image);
         end if;
      end loop;
      New_Line;
   end Degrees;

   Saved : Graph;
begin
   for V in 1 .. 8 loop
      Add_Vertex (G, V, Character'Val (Character'Pos ('a') + V - 1));
   end loop;
   Add_Edge (G, 1, 2, 4);
   Add_Edge (G, 1, 3, 1);
   Add_Edge (G, 3, 2, 2);
   Add_Edge (G, 2, 4, 5);
   Add_Edge (G, 3, 4, 8);
   Add_Edge (G, 4, 5, 3);
   Add_Edge (G, 5, 6, 1);
   Add_Edge (G, 6, 4, 2);
   Add_Edge (G, 6, 7, 6);
   Add_Edge (G, 7, 8, 1);
   Add_Edge (G, 8, 7, 1);
   Add_Edge (G, 1, 2, 3);
   Print (G, "graph");
   Degrees (G);
   BFS (1);
   DFS;
   Dijkstra (G, 1);
   Topo_Sort (G);
   Tarjan;
   Prim (Undirected (G), 1);
   Print (Transpose (G), "transpose");

   Saved := G;
   Remove_Edge (G, 6, 4);
   Remove_Edge (G, 8, 7);
   Topo_Sort (G);
   Remove_Vertex (G, 3);
   Print (G, "after removing c and two edges");
   Degrees (G);
   Dijkstra (G, 1);
   Tarjan;
   Put_Line ("saved unchanged: " & Boolean'Image (Saved /= G)
             & Saved (3).Out_D'Image);
   G := Saved;

   --  an Eulerian graph: a directed cycle structure
   G := (others => null);
   for V in 1 .. 6 loop
      Add_Vertex (G, V, Character'Val (Character'Pos ('p') + V - 1));
   end loop;
   Add_Edge (G, 1, 2, 1);
   Add_Edge (G, 2, 3, 1);
   Add_Edge (G, 3, 1, 1);
   Add_Edge (G, 3, 4, 1);
   Add_Edge (G, 4, 5, 1);
   Add_Edge (G, 5, 6, 1);
   Add_Edge (G, 6, 3, 1);
   Add_Edge (G, 2, 5, 1);
   Add_Edge (G, 5, 2, 1);
   Print (G, "euler graph");
   Euler_Circuit (1);
   Degrees (G);
   Tarjan;
   G := Saved;
   Saved := (others => null);
   BFS (1);
end Opt_Corpus3_E04_Graph;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: graph:
--  OUTPUT:   a -> b(3) c(1)
--  OUTPUT:   b -> d(5)
--  OUTPUT:   c -> b(2) d(8)
--  OUTPUT:   d -> e(3)
--  OUTPUT:   e -> f(1)
--  OUTPUT:   f -> d(2) g(6)
--  OUTPUT:   g -> h(1)
--  OUTPUT:   h -> g(1)
--  OUTPUT: out degrees: a 2 b 1 c 2 d 1 e 1 f 2 g 1 h 1
--  OUTPUT: bfs from a: a 0 b 1 c 1 d 2 e 3 f 4 g 5 h 6
--  OUTPUT: dfs: a 1/16 b 2/13 c 14/15 d 3/12 e 4/11 f 5/10 g 6/9 h 7/8
--  OUTPUT: dijkstra from a:
--  OUTPUT:   a 0 via a
--  OUTPUT:   b 3 via ab
--  OUTPUT:   c 1 via ac
--  OUTPUT:   d 8 via abd
--  OUTPUT:   e 11 via abde
--  OUTPUT:   f 12 via abdef
--  OUTPUT:   g 18 via abdefg
--  OUTPUT:   h 19 via abdefgh
--  OUTPUT: topological order: a c b (cycle: 5 left)
--  OUTPUT: strongly connected components:
--  OUTPUT:   scc 1: h g
--  OUTPUT:   scc 2: f e d
--  OUTPUT:   scc 3: b
--  OUTPUT:   scc 4: c
--  OUTPUT:   scc 5: a
--  OUTPUT: mst: c-b a-c b-d f-e d-f f-g g-h total 18
--  OUTPUT: transpose:
--  OUTPUT:   a ->
--  OUTPUT:   b -> a(3) c(2)
--  OUTPUT:   c -> a(1)
--  OUTPUT:   d -> b(5) c(8) f(2)
--  OUTPUT:   e -> d(3)
--  OUTPUT:   f -> e(1)
--  OUTPUT:   g -> f(6) h(1)
--  OUTPUT:   h -> g(1)
--  OUTPUT: topological order: a c b d e f g h
--  OUTPUT: after removing c and two edges:
--  OUTPUT:   a -> b(3)
--  OUTPUT:   b -> d(5)
--  OUTPUT:   d -> e(3)
--  OUTPUT:   e -> f(1)
--  OUTPUT:   f -> g(6)
--  OUTPUT:   g -> h(1)
--  OUTPUT:   h ->
--  OUTPUT: out degrees: a 1 b 1 d 1 e 1 f 1 g 1 h 0
--  OUTPUT: dijkstra from a:
--  OUTPUT:   a 0 via a
--  OUTPUT:   b 3 via ab
--  OUTPUT:   d 8 via abd
--  OUTPUT:   e 11 via abde
--  OUTPUT:   f 12 via abdef
--  OUTPUT:   g 18 via abdefg
--  OUTPUT:   h 19 via abdefgh
--  OUTPUT: strongly connected components:
--  OUTPUT:   scc 1: h
--  OUTPUT:   scc 2: g
--  OUTPUT:   scc 3: f
--  OUTPUT:   scc 4: e
--  OUTPUT:   scc 5: d
--  OUTPUT:   scc 6: b
--  OUTPUT:   scc 7: a
--  OUTPUT: saved unchanged: TRUE 2
--  OUTPUT: euler graph:
--  OUTPUT:   p -> q(1)
--  OUTPUT:   q -> r(1) t(1)
--  OUTPUT:   r -> p(1) s(1)
--  OUTPUT:   s -> t(1)
--  OUTPUT:   t -> q(1) u(1)
--  OUTPUT:   u -> r(1)
--  OUTPUT: euler circuit: p q r s t q t u r p
--  OUTPUT: out degrees: p 1 q 2 r 2 s 1 t 2 u 1
--  OUTPUT: strongly connected components:
--  OUTPUT:   scc 1: u t s r q p
--  OUTPUT: bfs from a: a 0 b 1 c 1 d 2 e 3 f 4 g 5 h 6

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: graph:
--  OUTPUT:   a -> b(3) c(1)
--  OUTPUT:   b -> d(5)
--  OUTPUT:   c -> b(2) d(8)
--  OUTPUT:   d -> e(3)
--  OUTPUT:   e -> f(1)
--  OUTPUT:   f -> d(2) g(6)
--  OUTPUT:   g -> h(1)
--  OUTPUT:   h -> g(1)
--  OUTPUT: out degrees: a 2 b 1 c 2 d 1 e 1 f 2 g 1 h 1
--  OUTPUT: bfs from a: a 0 b 1 c 1 d 2 e 3 f 4 g 5 h 6
--  OUTPUT: dfs: a 1/16 b 2/13 c 14/15 d 3/12 e 4/11 f 5/10 g 6/9 h 7/8
--  OUTPUT: dijkstra from a:
--  OUTPUT:   a 0 via a
--  OUTPUT:   b 3 via ab
--  OUTPUT:   c 1 via ac
--  OUTPUT:   d 8 via abd
--  OUTPUT:   e 11 via abde
--  OUTPUT:   f 12 via abdef
--  OUTPUT:   g 18 via abdefg
--  OUTPUT:   h 19 via abdefgh
--  OUTPUT: topological order: a c b (cycle: 5 left)
--  OUTPUT: strongly connected components:
--  OUTPUT:   scc 1: h g
--  OUTPUT:   scc 2: f e d
--  OUTPUT:   scc 3: b
--  OUTPUT:   scc 4: c
--  OUTPUT:   scc 5: a
--  OUTPUT: mst: c-b a-c b-d f-e d-f f-g g-h total 18
--  OUTPUT: transpose:
--  OUTPUT:   a ->
--  OUTPUT:   b -> a(3) c(2)
--  OUTPUT:   c -> a(1)
--  OUTPUT:   d -> b(5) c(8) f(2)
--  OUTPUT:   e -> d(3)
--  OUTPUT:   f -> e(1)
--  OUTPUT:   g -> f(6) h(1)
--  OUTPUT:   h -> g(1)
--  OUTPUT: topological order: a c b d e f g h
--  OUTPUT: after removing c and two edges:
--  OUTPUT:   a -> b(3)
--  OUTPUT:   b -> d(5)
--  OUTPUT:   d -> e(3)
--  OUTPUT:   e -> f(1)
--  OUTPUT:   f -> g(6)
--  OUTPUT:   g -> h(1)
--  OUTPUT:   h ->
--  OUTPUT: out degrees: a 1 b 1 d 1 e 1 f 1 g 1 h 0
--  OUTPUT: dijkstra from a:
--  OUTPUT:   a 0 via a
--  OUTPUT:   b 3 via ab
--  OUTPUT:   d 8 via abd
--  OUTPUT:   e 11 via abde
--  OUTPUT:   f 12 via abdef
--  OUTPUT:   g 18 via abdefg
--  OUTPUT:   h 19 via abdefgh
--  OUTPUT: strongly connected components:
--  OUTPUT:   scc 1: h
--  OUTPUT:   scc 2: g
--  OUTPUT:   scc 3: f
--  OUTPUT:   scc 4: e
--  OUTPUT:   scc 5: d
--  OUTPUT:   scc 6: b
--  OUTPUT:   scc 7: a
--  OUTPUT: saved unchanged: TRUE 2
--  OUTPUT: euler graph:
--  OUTPUT:   p -> q(1)
--  OUTPUT:   q -> r(1) t(1)
--  OUTPUT:   r -> p(1) s(1)
--  OUTPUT:   s -> t(1)
--  OUTPUT:   t -> q(1) u(1)
--  OUTPUT:   u -> r(1)
--  OUTPUT: euler circuit: p q r s t q t u r p
--  OUTPUT: out degrees: p 1 q 2 r 2 s 1 t 2 u 1
--  OUTPUT: strongly connected components:
--  OUTPUT:   scc 1: u t s r q p
--  OUTPUT: bfs from a: a 0 b 1 c 1 d 2 e 3 f 4 g 5 h 6
