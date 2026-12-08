--  Test copy of examples/graph.adb (unit renamed): built with the
--  interference check on and with -gnatp, at -O0 and -O2, under the memory
--  checker; the same output is expected in every variant.

--  A directed graph as an indexed set (AI22-0152-1, "an indexed set of
--  tree nodes, where the nodes are optional elements of a vector"): nodes
--  live in an array of optional nodes, edges are node ids. Ownership is a
--  tree (store -> nodes -> edge arrays); the cycle A -> B -> C -> A exists
--  only through ids. A removed node leaves a null slot, so a stale id is
--  detected with "Nodes (Id) = null"; ids are not reused here (see
--  slot_map.adb for reuse with generations).
--
--  Build: gnatmake -gnatX0 graph.adb (also -O2, -gnatp: same output;
--  valgrind-clean). No access types, no unchecked features.
--
--  Friction met while writing it (compiler at 3c180e53c):
--
--  1. "N : Node renames G.Nodes (From);" to shorten the paths
--     -> error: cannot rename part of optional object
--     Rewrite: spell out G.Nodes (From).Edges at every use.
--
--  2. Appending to an optional array: "N.Edges & To"
--     -> error: invalid operand types for operator "&"
--     ("Id_Array (N.Edges) & To" -> error: illegal operand for array
--     conversion). Rewrite: concatenate a slice of it,
--     "G.Nodes (From).Edges (G.Nodes (From).Edges'Range) & To", or copy
--     it into a constant of type Id_Array first.
--     Resolved in step 3.4: an optional array is accepted as an operand
--     of "&" (and of the other predefined operators, and in conversions);
--     Add_Edge now writes "G.Nodes (From).Edges & To".

--  3. A growable store from the standard library,
--     "package Node_Vectors is new Ada.Containers.Vectors
--        (Node_Id, null or Node);"
--     -> error: subtype name cannot be used as operand /
--        error: instantiation abandoned
--     Rewrite: the hand-written Store below (a discriminated record
--     holding the array, grown by building a bigger one and moving each
--     node with 'Move), or a vector of a record wrapping the optional
--     (slot_map.adb), which works.
--
--  4. "Name : null or String" for a node name of any length
--     -> error: null inclusion is not yet supported for types declared in
--        another unit
--     Rewrite: a discriminated Node (Len) with Name : String (1 .. Len);
--     optional elements of an indefinite type work.
--     Resolved in step 3.4: Node now has "Name : null or String" and no
--     discriminant.

--  No Program_Error "optional object is in use" was met: the traversals
--  read the store while recursing, and nothing replaces the store during
--  a traversal (Add_Node may replace it: see dom_tree.adb for the case
--  where a loop over a node's edges calls it).

pragma Extensions_Allowed (All_Extensions);
with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Example_Graph is

   type Node_Id is new Positive;
   type Id_Array is array (Positive range <>) of Node_Id;

   type Node is record
      Name  : null or String;
      Edges : null or Id_Array;
   end record;

   type Node_Array is array (Node_Id range <>) of null or Node;

   type Store (Capacity : Node_Id) is record
      Last  : Node_Id'Base := 0;
      Nodes : Node_Array (1 .. Capacity);
   end record;

   G : null or Store := Store'(Capacity => 2, Last => 0, Nodes => <>);

   procedure Grow (G : in out null or Store) is
      Bigger : null or Store :=
        Store'(Capacity => 2 * G.Capacity, Last => G.Last, Nodes => <>);
   begin
      for I in G.Nodes'Range loop
         Bigger.Nodes (I) := G.Nodes (I)'Move;
      end loop;
      G := Bigger'Move;
   end Grow;

   function Add_Node (G : in out null or Store; Name : String) return Node_Id
   is
   begin
      if G.Last = G.Capacity then
         Grow (G);
      end if;
      G.Last := G.Last + 1;
      G.Nodes (G.Last) := Node'(Name => Name, Edges => null);
      return G.Last;
   end Add_Node;

   procedure Add_Edge (G : in out null or Store; From, To : Node_Id) is
   begin
      if G.Nodes (From).Edges = null then
         G.Nodes (From).Edges := Id_Array'(1 => To);
      else
         G.Nodes (From).Edges := G.Nodes (From).Edges & To;
      end if;
   end Add_Edge;

   procedure Remove_Node (G : in out null or Store; Id : Node_Id) is
   begin
      G.Nodes (Id) := null;
   end Remove_Node;

   function Exists (G : null or Store; Id : Node_Id) return Boolean is
     (Id <= G.Last and then G.Nodes (Id) /= null);

   --  Drop the edges that point to removed nodes; an edge list that
   --  becomes empty becomes null.
   procedure Purge_Stale_Edges (G : in out null or Store) is
   begin
      for I in 1 .. G.Last loop
         if G.Nodes (I) /= null and then G.Nodes (I).Edges /= null then
            declare
               Kept : Id_Array (1 .. G.Nodes (I).Edges'Length);
               N    : Natural := 0;
            begin
               for To of G.Nodes (I).Edges loop
                  if Exists (G, To) then
                     N := N + 1;
                     Kept (N) := To;
                  end if;
               end loop;
               if N = 0 then
                  G.Nodes (I).Edges := null;
               elsif N < Kept'Length then
                  G.Nodes (I).Edges := Kept (1 .. N);
               end if;
            end;
         end if;
      end loop;
   end Purge_Stale_Edges;

   type Colour is (White, Grey, Black);
   type Colour_Array is array (Node_Id range <>) of Colour;

   procedure DFS (G : null or Store; Start : Node_Id) is
      Visited : array (1 .. G.Last) of Boolean := (others => False);
      procedure Visit (Id : Node_Id) is
      begin
         if not Exists (G, Id) then
            Put (" [stale" & Id'Image & "]");
            return;
         end if;
         if Visited (Id) then
            return;
         end if;
         Visited (Id) := True;
         Put (" " & G.Nodes (Id).Name);
         if G.Nodes (Id).Edges /= null then
            for To of G.Nodes (Id).Edges loop
               Visit (To);
            end loop;
         end if;
      end Visit;
   begin
      Put ("dfs from " & G.Nodes (Start).Name & ":");
      Visit (Start);
      New_Line;
   end DFS;

   function Has_Cycle (G : null or Store) return Boolean is
      Mark : Colour_Array (1 .. G.Last) := (others => White);
      function Visit (Id : Node_Id) return Boolean is
      begin
         Mark (Id) := Grey;
         if G.Nodes (Id).Edges /= null then
            for To of G.Nodes (Id).Edges loop
               if Exists (G, To) then
                  if Mark (To) = Grey then
                     Put ("back edge " & G.Nodes (Id).Name & " -> "
                          & G.Nodes (To).Name & "; ");
                     return True;
                  elsif Mark (To) = White and then Visit (To) then
                     return True;
                  end if;
               end if;
            end loop;
         end if;
         Mark (Id) := Black;
         return False;
      end Visit;
   begin
      for Id in Mark'Range loop
         if Exists (G, Id) and then Mark (Id) = White and then Visit (Id) then
            return True;
         end if;
      end loop;
      return False;
   end Has_Cycle;

   procedure Print (G : null or Store) is
   begin
      for I in 1 .. G.Last loop
         Put (I'Image & " ");
         if G.Nodes (I) = null then
            Put ("(removed)");
         else
            Put (G.Nodes (I).Name & ":");
            if G.Nodes (I).Edges /= null then
               for E of G.Nodes (I).Edges loop
                  Put (E'Image);
               end loop;
            end if;
         end if;
         New_Line;
      end loop;
   end Print;

   A, B, C, D, E : Node_Id;
begin
   A := Add_Node (G, "Alpha");
   B := Add_Node (G, "Beta");
   C := Add_Node (G, "Gamma");
   D := Add_Node (G, "Delta");
   E := Add_Node (G, "Eps");
   Add_Edge (G, A, B);
   Add_Edge (G, B, C);
   Add_Edge (G, C, A);
   Add_Edge (G, C, D);
   Add_Edge (G, D, E);
   Add_Edge (G, A, E);
   Put_Line ("capacity" & G.Capacity'Image & " nodes" & G.Last'Image);
   Print (G);
   DFS (G, A);
   Put_Line ("cycle: " & Has_Cycle (G)'Image);
   Remove_Node (G, B);
   Put_Line ("removed B; stale: " & Boolean'Image (not Exists (G, B)));
   Print (G);
   DFS (G, A);
   DFS (G, C);
   Put_Line ("cycle: " & Has_Cycle (G)'Image);
   Purge_Stale_Edges (G);
   declare
      F : constant Node_Id := Add_Node (G, "Phi");
   begin
      Add_Edge (G, D, F);
      Add_Edge (G, F, C);
      Put_Line ("purged, added Phi (id" & F'Image & ", B's id" & B'Image
                & " not reused)");
   end;
   Print (G);
   DFS (G, C);
   Put_Line ("cycle: " & Has_Cycle (G)'Image);
end Opt_Example_Graph;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: capacity 8 nodes 5
--  OUTPUT:  1 Alpha: 2 5
--  OUTPUT:  2 Beta: 3
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5
--  OUTPUT:  5 Eps:
--  OUTPUT: dfs from Alpha: Alpha Beta Gamma Delta Eps
--  OUTPUT: back edge Gamma -> Alpha; cycle: TRUE
--  OUTPUT: removed B; stale: TRUE
--  OUTPUT:  1 Alpha: 2 5
--  OUTPUT:  2 (removed)
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5
--  OUTPUT:  5 Eps:
--  OUTPUT: dfs from Alpha: Alpha [stale 2] Eps
--  OUTPUT: dfs from Gamma: Gamma Alpha [stale 2] Eps Delta
--  OUTPUT: cycle: FALSE
--  OUTPUT: purged, added Phi (id 6, B's id 2 not reused)
--  OUTPUT:  1 Alpha: 5
--  OUTPUT:  2 (removed)
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5 6
--  OUTPUT:  5 Eps:
--  OUTPUT:  6 Phi: 3
--  OUTPUT: dfs from Gamma: Gamma Alpha Eps Delta Phi
--  OUTPUT: back edge Phi -> Gamma; cycle: TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: capacity 8 nodes 5
--  OUTPUT:  1 Alpha: 2 5
--  OUTPUT:  2 Beta: 3
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5
--  OUTPUT:  5 Eps:
--  OUTPUT: dfs from Alpha: Alpha Beta Gamma Delta Eps
--  OUTPUT: back edge Gamma -> Alpha; cycle: TRUE
--  OUTPUT: removed B; stale: TRUE
--  OUTPUT:  1 Alpha: 2 5
--  OUTPUT:  2 (removed)
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5
--  OUTPUT:  5 Eps:
--  OUTPUT: dfs from Alpha: Alpha [stale 2] Eps
--  OUTPUT: dfs from Gamma: Gamma Alpha [stale 2] Eps Delta
--  OUTPUT: cycle: FALSE
--  OUTPUT: purged, added Phi (id 6, B's id 2 not reused)
--  OUTPUT:  1 Alpha: 5
--  OUTPUT:  2 (removed)
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5 6
--  OUTPUT:  5 Eps:
--  OUTPUT:  6 Phi: 3
--  OUTPUT: dfs from Gamma: Gamma Alpha Eps Delta Phi
--  OUTPUT: back edge Phi -> Gamma; cycle: TRUE

--  TEST: run -gnatX0 -gnatp
--  VALGRIND
--  OUTPUT: capacity 8 nodes 5
--  OUTPUT:  1 Alpha: 2 5
--  OUTPUT:  2 Beta: 3
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5
--  OUTPUT:  5 Eps:
--  OUTPUT: dfs from Alpha: Alpha Beta Gamma Delta Eps
--  OUTPUT: back edge Gamma -> Alpha; cycle: TRUE
--  OUTPUT: removed B; stale: TRUE
--  OUTPUT:  1 Alpha: 2 5
--  OUTPUT:  2 (removed)
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5
--  OUTPUT:  5 Eps:
--  OUTPUT: dfs from Alpha: Alpha [stale 2] Eps
--  OUTPUT: dfs from Gamma: Gamma Alpha [stale 2] Eps Delta
--  OUTPUT: cycle: FALSE
--  OUTPUT: purged, added Phi (id 6, B's id 2 not reused)
--  OUTPUT:  1 Alpha: 5
--  OUTPUT:  2 (removed)
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5 6
--  OUTPUT:  5 Eps:
--  OUTPUT:  6 Phi: 3
--  OUTPUT: dfs from Gamma: Gamma Alpha Eps Delta Phi
--  OUTPUT: back edge Phi -> Gamma; cycle: TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  VALGRIND
--  OUTPUT: capacity 8 nodes 5
--  OUTPUT:  1 Alpha: 2 5
--  OUTPUT:  2 Beta: 3
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5
--  OUTPUT:  5 Eps:
--  OUTPUT: dfs from Alpha: Alpha Beta Gamma Delta Eps
--  OUTPUT: back edge Gamma -> Alpha; cycle: TRUE
--  OUTPUT: removed B; stale: TRUE
--  OUTPUT:  1 Alpha: 2 5
--  OUTPUT:  2 (removed)
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5
--  OUTPUT:  5 Eps:
--  OUTPUT: dfs from Alpha: Alpha [stale 2] Eps
--  OUTPUT: dfs from Gamma: Gamma Alpha [stale 2] Eps Delta
--  OUTPUT: cycle: FALSE
--  OUTPUT: purged, added Phi (id 6, B's id 2 not reused)
--  OUTPUT:  1 Alpha: 5
--  OUTPUT:  2 (removed)
--  OUTPUT:  3 Gamma: 1 4
--  OUTPUT:  4 Delta: 5 6
--  OUTPUT:  5 Eps:
--  OUTPUT:  6 Phi: 3
--  OUTPUT: dfs from Gamma: Gamma Alpha Eps Delta Phi
--  OUTPUT: back edge Phi -> Gamma; cycle: TRUE
