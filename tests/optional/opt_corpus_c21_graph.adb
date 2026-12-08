--  Non-interference corpus (review6/corpus/src/c21_graph.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Graph algorithms on an adjacency structure: an array of optional edge
--  lists, BFS with a FIFO queue of optional cells, Dijkstra with a
--  binary heap kept in an array of optional records (sift with swaps of
--  array elements), edge removal while walking another vertex's list.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C21_Graph is

   subtype Vertex is Positive range 1 .. 7;

   type Edge is record
      To     : Vertex;
      Weight : Positive;
      Next   : null or Edge;
   end record;

   type Adjacency is array (Vertex) of null or Edge;

   procedure Connect (G : in out Adjacency; A, B : Vertex; W : Positive) is
   begin
      G (A) := Edge'(To => B, Weight => W, Next => G (A));
      G (B) := Edge'(To => A, Weight => W, Next => G (B));
   end Connect;

   procedure Disconnect (L : in out null or Edge; To : Vertex) is
   begin
      if L = null then
         return;
      elsif L.To = To then
         L := L.Next;
      else
         Disconnect (L.Next, To);
      end if;
   end Disconnect;

   --  FIFO queue
   type Q_Cell is record
      V    : Vertex;
      Next : null or Q_Cell;
   end record;
   type Queue is record
      Head : null or Q_Cell;
   end record;

   procedure Put (Q : in out Queue; V : Vertex) is
      procedure Add (C : in out null or Q_Cell) is
      begin
         if C = null then
            C := Q_Cell'(V, null);
         else
            Add (C.Next);
         end if;
      end Add;
   begin
      Add (Q.Head);
   end Put;

   procedure Get (Q : in out Queue; V : out Vertex) is
   begin
      V := Q.Head.V;
      Q.Head := Q.Head.Next;
   end Get;

   type Dist_Arr is array (Vertex) of Natural;

   function BFS (G : Adjacency; From : Vertex) return Dist_Arr is
      D : Dist_Arr := (others => Natural'Last);
      Q : Queue;
      V : Vertex;
      E : null or Edge;
   begin
      D (From) := 0;
      Put (Q, From);
      while Q.Head /= null loop
         Get (Q, V);
         E := G (V);
         while E /= null loop
            if D (E.To) = Natural'Last then
               D (E.To) := D (V) + 1;
               Put (Q, E.To);
            end if;
            E := E.Next;
         end loop;
      end loop;
      return D;
   end BFS;

   --  binary heap of optional entries
   type H_Entry is record
      Dist : Natural;
      V    : Vertex;
   end record;
   subtype Opt_Entry is null or H_Entry;
   type Heap_Arr is array (1 .. 64) of Opt_Entry;
   type Heap is record
      A : Heap_Arr;
      N : Natural := 0;
   end record;

   procedure Swap (X, Y : in out null or H_Entry) is
      T : constant Opt_Entry := X;
   begin
      X := Y;
      Y := T;
   end Swap;

   procedure Push (H : in out Heap; D : Natural; V : Vertex) is
      I : Positive;
   begin
      H.N := H.N + 1;
      H.A (H.N) := H_Entry'(D, V);
      I := H.N;
      while I > 1 and then H.A (I / 2).Dist > H.A (I).Dist loop
         Swap (H.A (I / 2), H.A (I));
         I := I / 2;
      end loop;
   end Push;

   procedure Pop (H : in out Heap; E : out H_Entry) is
      I : Positive := 1;
      C : Positive;
   begin
      E := H.A (1);
      H.A (1) := H.A (H.N);
      H.A (H.N) := null;
      H.N := H.N - 1;
      loop
         C := 2 * I;
         exit when C > H.N;
         if C < H.N and then H.A (C + 1).Dist < H.A (C).Dist then
            C := C + 1;
         end if;
         exit when H.A (I).Dist <= H.A (C).Dist;
         Swap (H.A (I), H.A (C));
         I := C;
      end loop;
   end Pop;

   function Dijkstra (G : Adjacency; From : Vertex) return Dist_Arr is
      D : Dist_Arr := (others => Natural'Last);
      H : Heap;
      Top : H_Entry;
      E : null or Edge;
   begin
      D (From) := 0;
      Push (H, 0, From);
      while H.N > 0 loop
         Pop (H, Top);
         if Top.Dist = D (Top.V) then
            E := G (Top.V);
            while E /= null loop
               if D (Top.V) + E.Weight < D (E.To) then
                  D (E.To) := D (Top.V) + E.Weight;
                  Push (H, D (E.To), E.To);
               end if;
               E := E.Next;
            end loop;
         end if;
      end loop;
      return D;
   end Dijkstra;

   procedure Show (Title : String; D : Dist_Arr) is
   begin
      Put (Title & ":");
      for X of D loop
         if X = Natural'Last then
            Put (" inf");
         else
            Put (X'Image);
         end if;
      end loop;
      New_Line;
   end Show;

   G : null or Adjacency;
   Cur : null or Edge;
begin
   G := Adjacency'(others => null);
   Connect (G, 1, 2, 7);
   Connect (G, 1, 3, 9);
   Connect (G, 1, 6, 14);
   Connect (G, 2, 3, 10);
   Connect (G, 2, 4, 15);
   Connect (G, 3, 4, 11);
   Connect (G, 3, 6, 2);
   Connect (G, 4, 5, 6);
   Connect (G, 5, 6, 9);
   Show ("bfs", BFS (G, 1));
   Show ("dijkstra", Dijkstra (G, 1));
   --  walk the list of vertex 3 while removing the back edges from the
   --  OTHER vertices' lists (siblings in the array)
   Cur := G (3);
   while Cur /= null loop
      Disconnect (G (Cur.To), 3);
      Cur := Cur.Next;
   end loop;
   G (3) := null;
   Show ("without 3", Dijkstra (G, 1));
   for L of G loop
      if L /= null and then L.Next = null then
         L := null;   --  drop vertices of degree 1
      end if;
   end loop;
   Show ("pruned", BFS (G, 1));
   G := null;
end Opt_Corpus_C21_Graph;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: bfs: 0 1 1 2 2 1 inf
--  OUTPUT: dijkstra: 0 7 9 20 20 11 inf
--  OUTPUT: without 3: 0 7 inf 22 23 14 inf
--  OUTPUT: pruned: 0 1 inf 2 2 1 inf

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: bfs: 0 1 1 2 2 1 inf
--  OUTPUT: dijkstra: 0 7 9 20 20 11 inf
--  OUTPUT: without 3: 0 7 inf 22 23 14 inf
--  OUTPUT: pruned: 0 1 inf 2 2 1 inf

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: bfs: 0 1 1 2 2 1 inf
--  OUTPUT: dijkstra: 0 7 9 20 20 11 inf
--  OUTPUT: without 3: 0 7 inf 22 23 14 inf
--  OUTPUT: pruned: 0 1 inf 2 2 1 inf

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: bfs: 0 1 1 2 2 1 inf
--  OUTPUT: dijkstra: 0 7 9 20 20 11 inf
--  OUTPUT: without 3: 0 7 inf 22 23 14 inf
--  OUTPUT: pruned: 0 1 inf 2 2 1 inf
