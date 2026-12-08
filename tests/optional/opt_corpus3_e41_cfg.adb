--  Review 8 corpus program (tools/review8/c/src/e41_cfg.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Control-flow graph of a small function: an array of optional basic
--  blocks, each owning an optional list of instructions and an optional
--  list of successor indices. Computes predecessors, removes unreachable
--  blocks, merges straight-line block pairs (moving the instruction list
--  of one block into another), computes dominators by iterative dataflow,
--  immediate dominators, a dominator tree (optional first-child /
--  next-sibling tree) and live variables.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E41_Cfg is

   Max_B : constant := 10;
   subtype Block_Id is Positive range 1 .. Max_B;
   subtype Var is Character range 'a' .. 'h';
   type Var_Set is array (Var) of Boolean;
   type Block_Set is array (Block_Id) of Boolean;
   No_Vars : constant Var_Set := (others => False);

   type Instr_Kind is (Assign, Branch, Ret);

   type Instr is record
      Kind   : Instr_Kind;
      Target : Character := ' ';     --  defined variable
      Uses   : Var_Set := No_Vars;
      Next   : null or Instr;
   end record;
   subtype Code is null or Instr;

   type Succ is record
      To   : Block_Id;
      Next : null or Succ;
   end record;
   subtype Succ_List is null or Succ;

   type Basic_Block is record
      Label  : Character;
      Body_C : Code;
      Succs  : Succ_List;
      Preds  : Natural := 0;
   end record;

   type CFG is array (Block_Id) of null or Basic_Block;

   type Dom_Node is record
      Block   : Block_Id;
      Child   : null or Dom_Node;
      Sibling : null or Dom_Node;
   end record;
   subtype Dom_Tree is null or Dom_Node;

   G : CFG;

   function Uses (S : String) return Var_Set is
      R : Var_Set := No_Vars;
   begin
      for C of S loop
         R (C) := True;
      end loop;
      return R;
   end Uses;

   procedure Emit (C : in out Code; I : Instr) is
   begin
      if C = null then
         C := I;
      else
         Emit (C.Next, I);
      end if;
   end Emit;

   procedure Add_Succ (L : in out Succ_List; To : Block_Id) is
   begin
      if L = null then
         L := Succ'(To => To, Next => null);
      elsif L.To /= To then
         Add_Succ (L.Next, To);
      end if;
   end Add_Succ;

   procedure Def (B : Block_Id; Target : Var; U : String) is
   begin
      Emit (G (B).Body_C, (Kind => Assign, Target => Target, Uses => Uses (U),
                           Next => null));
   end Def;

   procedure New_Block (B : Block_Id; L : Character) is
   begin
      G (B) := Basic_Block'(Label => L, Body_C => null, Succs => null,
                            Preds => 0);
   end New_Block;

   procedure Edge (From, To : Block_Id) is
   begin
      Add_Succ (G (From).Succs, To);
   end Edge;

   procedure Compute_Preds is
      S : Succ_List;
   begin
      for B in G'Range loop
         if G (B) /= null then
            G (B).Preds := 0;
         end if;
      end loop;
      for B in G'Range loop
         if G (B) /= null then
            S := G (B).Succs;
            while S /= null loop
               G (S.To).Preds := G (S.To).Preds + 1;
               S := S.Next;
            end loop;
         end if;
      end loop;
   end Compute_Preds;

   function Instr_Count (C : Code) return Natural is
     (if C = null then 0 else 1 + Instr_Count (C.Next));

   procedure Print (Title : String) is
      S : Succ_List;
      C : Code;
   begin
      Put_Line (Title & ":");
      for B in G'Range loop
         if G (B) /= null then
            Put ("  " & G (B).Label & " (preds" & G (B).Preds'Image & "):");
            C := G (B).Body_C;
            while C /= null loop
               case C.Kind is
                  when Assign =>
                     Put (" " & C.Target & "=");
                     for V in Var loop
                        if C.Uses (V) then
                           Put (V);
                        end if;
                     end loop;
                  when Branch => Put (" br");
                  when Ret    => Put (" ret");
               end case;
               C := C.Next;
            end loop;
            Put (" ->");
            S := G (B).Succs;
            while S /= null loop
               Put (" " & G (S.To).Label);
               S := S.Next;
            end loop;
            New_Line;
         end if;
      end loop;
   end Print;

   procedure Remove_Unreachable (Entry_B : Block_Id) is
      Seen  : Block_Set := (others => False);
      Stack : array (1 .. Max_B * Max_B) of Block_Id;
      Sp    : Natural := 1;
   begin
      Stack (1) := Entry_B;
      while Sp > 0 loop
         declare
            B : constant Block_Id := Stack (Sp);
            S : Succ_List;
         begin
            Sp := Sp - 1;
            if not Seen (B) then
               Seen (B) := True;
               S := G (B).Succs;
               while S /= null loop
                  Sp := Sp + 1;
                  Stack (Sp) := S.To;
                  S := S.Next;
               end loop;
            end if;
         end;
      end loop;
      for B in G'Range loop
         if G (B) /= null and then not Seen (B) then
            Put_Line ("  removing unreachable " & G (B).Label);
            G (B) := null;
         end if;
      end loop;
      Compute_Preds;
   end Remove_Unreachable;

   --  Append the instructions of From to the end of Into
   procedure Append_Code (Into : in out Code; From : Code) is
   begin
      if Into = null then
         Into := From;
      else
         Append_Code (Into.Next, From);
      end if;
   end Append_Code;

   procedure Merge_Blocks is
      Changed : Boolean := True;
   begin
      while Changed loop
         Changed := False;
         for B in G'Range loop
            if G (B) /= null and then G (B).Succs /= null
              and then G (B).Succs.Next = null
            then
               declare
                  S : constant Block_Id := G (B).Succs.To;
               begin
                  if S /= B and then G (S).Preds = 1 and then S /= 1 then
                     Put_Line ("  merging " & G (S).Label & " into "
                               & G (B).Label);
                     Append_Code (G (B).Body_C, G (S).Body_C);
                     G (B).Succs := G (S).Succs;
                     G (S) := null;
                     Compute_Preds;
                     Changed := True;
                     exit;
                  end if;
               end;
            end if;
         end loop;
      end loop;
   end Merge_Blocks;

   type Dom_Sets is array (Block_Id) of Block_Set;

   function Dominators return Dom_Sets is
      D       : Dom_Sets := (others => (others => True));
      Changed : Boolean := True;
   begin
      D (1) := (others => False);
      D (1) (1) := True;
      while Changed loop
         Changed := False;
         for B in 2 .. Max_B loop
            if G (B) /= null then
               declare
                  New_D : Block_Set := (others => True);
                  Any   : Boolean := False;
               begin
                  for P in G'Range loop
                     if G (P) /= null then
                        declare
                           S : Succ_List := G (P).Succs;
                        begin
                           while S /= null loop
                              if S.To = B then
                                 New_D := New_D and D (P);
                                 Any := True;
                              end if;
                              S := S.Next;
                           end loop;
                        end;
                     end if;
                  end loop;
                  if not Any then
                     New_D := (others => False);
                  end if;
                  New_D (B) := True;
                  if New_D /= D (B) then
                     D (B) := New_D;
                     Changed := True;
                  end if;
               end;
            end if;
         end loop;
      end loop;
      return D;
   end Dominators;

   function Count (S : Block_Set) return Natural is
      N : Natural := 0;
   begin
      for B in S'Range loop
         if S (B) and then G (B) /= null then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Count;

   procedure Add_Child (T : in out Dom_Tree; Parent, Child : Block_Id;
                        Done : out Boolean) is
   begin
      Done := False;
      if T = null then
         return;
      elsif T.Block = Parent then
         T.Child := Dom_Node'(Block => Child, Child => null,
                              Sibling => T.Child);
         Done := True;
      else
         Add_Child (T.Child, Parent, Child, Done);
         if not Done then
            Add_Child (T.Sibling, Parent, Child, Done);
         end if;
      end if;
   end Add_Child;

   procedure Print_Tree (T : Dom_Tree; Indent : Natural) is
   begin
      if T /= null then
         Put_Line ((1 .. Indent => ' ') & G (T.Block).Label);
         Print_Tree (T.Child, Indent + 2);
         Print_Tree (T.Sibling, Indent);
      end if;
   end Print_Tree;

   procedure Dominator_Report is
      D    : constant Dom_Sets := Dominators;
      Idom : array (Block_Id) of Natural := (others => 0);
      Tree : Dom_Tree := Dom_Node'(Block => 1, Child => null,
                                   Sibling => null);
      Done : Boolean;
   begin
      for B in 2 .. Max_B loop
         if G (B) /= null then
            --  the strict dominator with the largest dominator set
            for C in G'Range loop
               if C /= B and then D (B) (C) and then G (C) /= null
                 and then Count (D (C)) = Count (D (B)) - 1
               then
                  Idom (B) := C;
               end if;
            end loop;
         end if;
      end loop;
      Put ("  idom:");
      for B in G'Range loop
         if G (B) /= null and then Idom (B) /= 0 then
            Put (" " & G (B).Label & "<" & G (Idom (B)).Label);
         end if;
      end loop;
      New_Line;
      --  insert in order of depth so parents exist first
      for Depth in 2 .. Max_B loop
         for B in reverse G'Range loop
            if G (B) /= null and then Idom (B) /= 0
              and then Count (D (B)) = Depth
            then
               Add_Child (Tree, Idom (B), B, Done);
            end if;
         end loop;
      end loop;
      Put_Line ("  dominator tree:");
      Print_Tree (Tree, 4);
   end Dominator_Report;

   procedure Liveness is
      Live_In, Live_Out : array (Block_Id) of Var_Set :=
        (others => No_Vars);
      Changed : Boolean := True;
      Rounds  : Natural := 0;
   begin
      while Changed loop
         Changed := False;
         Rounds := Rounds + 1;
         for B in reverse G'Range loop
            if G (B) /= null then
               declare
                  Out_S : Var_Set := No_Vars;
                  In_S  : Var_Set;
                  S     : Succ_List := G (B).Succs;
                  Instrs : array (1 .. Instr_Count (G (B).Body_C)) of Instr;
                  C     : Code := G (B).Body_C;
                  N     : Natural := 0;
               begin
                  while S /= null loop
                     Out_S := Out_S or Live_In (S.To);
                     S := S.Next;
                  end loop;
                  while C /= null loop
                     N := N + 1;
                     Instrs (N) := C;
                     C := C.Next;
                  end loop;
                  In_S := Out_S;
                  for I in reverse Instrs'Range loop
                     if Instrs (I).Kind = Assign then
                        In_S (Instrs (I).Target) := False;
                     end if;
                     In_S := In_S or Instrs (I).Uses;
                  end loop;
                  if In_S /= Live_In (B) or else Out_S /= Live_Out (B) then
                     Live_In (B) := In_S;
                     Live_Out (B) := Out_S;
                     Changed := True;
                  end if;
               end;
            end if;
         end loop;
      end loop;
      Put_Line ("  liveness converged after" & Rounds'Image & " rounds:");
      for B in G'Range loop
         if G (B) /= null then
            Put ("    " & G (B).Label & " in {");
            for V in Var loop
               if Live_In (B) (V) then
                  Put (V);
               end if;
            end loop;
            Put ("} out {");
            for V in Var loop
               if Live_Out (B) (V) then
                  Put (V);
               end if;
            end loop;
            Put_Line ("}");
         end if;
      end loop;
   end Liveness;

   Original : CFG;
begin
   --  A: a = 1; b = 2         -> B
   --  B: c = a + b; br        -> C, F     (loop header)
   --  C: d = c                -> D
   --  D: a = d + a; br        -> B, E
   --  E: e = a                -> F
   --  F: f = c + e; ret
   --  G: g = h  (unreachable) -> F
   --  H: b = b (unreachable)  -> G
   New_Block (1, 'A');
   New_Block (2, 'B');
   New_Block (3, 'C');
   New_Block (4, 'D');
   New_Block (5, 'E');
   New_Block (6, 'F');
   New_Block (7, 'G');
   New_Block (8, 'H');
   Def (1, 'a', "");
   Def (1, 'b', "");
   Def (2, 'c', "ab");
   Emit (G (2).Body_C, (Kind => Branch, Target => ' ', Uses => Uses ("c"),
                        Next => null));
   Def (3, 'd', "c");
   Def (4, 'a', "da");
   Emit (G (4).Body_C, (Kind => Branch, Target => ' ', Uses => Uses ("a"),
                        Next => null));
   Def (5, 'e', "a");
   Def (6, 'f', "ce");
   Emit (G (6).Body_C, (Kind => Ret, Target => ' ', Uses => Uses ("f"),
                        Next => null));
   Def (7, 'g', "h");
   Def (8, 'b', "b");
   Edge (1, 2);
   Edge (2, 3);
   Edge (2, 6);
   Edge (3, 4);
   Edge (4, 2);
   Edge (4, 5);
   Edge (5, 6);
   Edge (7, 6);
   Edge (8, 7);
   Compute_Preds;
   Print ("cfg");
   Original := G;
   Dominator_Report;
   Liveness;

   Remove_Unreachable (1);
   Merge_Blocks;
   Print ("simplified");
   Dominator_Report;
   Liveness;
   declare
      Total : Natural := 0;
   begin
      for B in G'Range loop
         if G (B) /= null then
            Total := Total + Instr_Count (G (B).Body_C);
         end if;
      end loop;
      Put_Line ("instructions:" & Total'Image & ", original blocks kept: "
                & Boolean'Image (Original (7) /= null)
                & ", graphs equal: " & Boolean'Image (Original = G));
   end;
   G := Original;
   Compute_Preds;
   Print ("restored");
end Opt_Corpus3_E41_Cfg;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: cfg:
--  OUTPUT:   A (preds 0): a= b= -> B
--  OUTPUT:   B (preds 2): c=ab br -> C F
--  OUTPUT:   C (preds 1): d=c -> D
--  OUTPUT:   D (preds 1): a=ad br -> B E
--  OUTPUT:   E (preds 1): e=a -> F
--  OUTPUT:   F (preds 3): f=ce ret ->
--  OUTPUT:   G (preds 1): g=h -> F
--  OUTPUT:   H (preds 0): b=b -> G
--  OUTPUT:   idom: B<A C<B D<C E<D G<H
--  OUTPUT:   dominator tree:
--  OUTPUT:     A
--  OUTPUT:       B
--  OUTPUT:         C
--  OUTPUT:           D
--  OUTPUT:             E
--  OUTPUT:   liveness converged after 4 rounds:
--  OUTPUT:     A in {e} out {abe}
--  OUTPUT:     B in {abe} out {abce}
--  OUTPUT:     C in {abce} out {abcde}
--  OUTPUT:     D in {abcde} out {abce}
--  OUTPUT:     E in {ac} out {ce}
--  OUTPUT:     F in {ce} out {}
--  OUTPUT:     G in {ceh} out {ce}
--  OUTPUT:     H in {bceh} out {ceh}
--  OUTPUT:   removing unreachable G
--  OUTPUT:   removing unreachable H
--  OUTPUT:   merging D into C
--  OUTPUT: simplified:
--  OUTPUT:   A (preds 0): a= b= -> B
--  OUTPUT:   B (preds 2): c=ab br -> C F
--  OUTPUT:   C (preds 1): d=c a=ad br -> B E
--  OUTPUT:   E (preds 1): e=a -> F
--  OUTPUT:   F (preds 2): f=ce ret ->
--  OUTPUT:   idom: B<A C<B E<C F<B
--  OUTPUT:   dominator tree:
--  OUTPUT:     A
--  OUTPUT:       B
--  OUTPUT:         C
--  OUTPUT:           E
--  OUTPUT:         F
--  OUTPUT:   liveness converged after 3 rounds:
--  OUTPUT:     A in {e} out {abe}
--  OUTPUT:     B in {abe} out {abce}
--  OUTPUT:     C in {abce} out {abce}
--  OUTPUT:     E in {ac} out {ce}
--  OUTPUT:     F in {ce} out {}
--  OUTPUT: instructions: 10, original blocks kept: TRUE, graphs equal: FALSE
--  OUTPUT: restored:
--  OUTPUT:   A (preds 0): a= b= -> B
--  OUTPUT:   B (preds 2): c=ab br -> C F
--  OUTPUT:   C (preds 1): d=c -> D
--  OUTPUT:   D (preds 1): a=ad br -> B E
--  OUTPUT:   E (preds 1): e=a -> F
--  OUTPUT:   F (preds 3): f=ce ret ->
--  OUTPUT:   G (preds 1): g=h -> F
--  OUTPUT:   H (preds 0): b=b -> G

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: cfg:
--  OUTPUT:   A (preds 0): a= b= -> B
--  OUTPUT:   B (preds 2): c=ab br -> C F
--  OUTPUT:   C (preds 1): d=c -> D
--  OUTPUT:   D (preds 1): a=ad br -> B E
--  OUTPUT:   E (preds 1): e=a -> F
--  OUTPUT:   F (preds 3): f=ce ret ->
--  OUTPUT:   G (preds 1): g=h -> F
--  OUTPUT:   H (preds 0): b=b -> G
--  OUTPUT:   idom: B<A C<B D<C E<D G<H
--  OUTPUT:   dominator tree:
--  OUTPUT:     A
--  OUTPUT:       B
--  OUTPUT:         C
--  OUTPUT:           D
--  OUTPUT:             E
--  OUTPUT:   liveness converged after 4 rounds:
--  OUTPUT:     A in {e} out {abe}
--  OUTPUT:     B in {abe} out {abce}
--  OUTPUT:     C in {abce} out {abcde}
--  OUTPUT:     D in {abcde} out {abce}
--  OUTPUT:     E in {ac} out {ce}
--  OUTPUT:     F in {ce} out {}
--  OUTPUT:     G in {ceh} out {ce}
--  OUTPUT:     H in {bceh} out {ceh}
--  OUTPUT:   removing unreachable G
--  OUTPUT:   removing unreachable H
--  OUTPUT:   merging D into C
--  OUTPUT: simplified:
--  OUTPUT:   A (preds 0): a= b= -> B
--  OUTPUT:   B (preds 2): c=ab br -> C F
--  OUTPUT:   C (preds 1): d=c a=ad br -> B E
--  OUTPUT:   E (preds 1): e=a -> F
--  OUTPUT:   F (preds 2): f=ce ret ->
--  OUTPUT:   idom: B<A C<B E<C F<B
--  OUTPUT:   dominator tree:
--  OUTPUT:     A
--  OUTPUT:       B
--  OUTPUT:         C
--  OUTPUT:           E
--  OUTPUT:         F
--  OUTPUT:   liveness converged after 3 rounds:
--  OUTPUT:     A in {e} out {abe}
--  OUTPUT:     B in {abe} out {abce}
--  OUTPUT:     C in {abce} out {abce}
--  OUTPUT:     E in {ac} out {ce}
--  OUTPUT:     F in {ce} out {}
--  OUTPUT: instructions: 10, original blocks kept: TRUE, graphs equal: FALSE
--  OUTPUT: restored:
--  OUTPUT:   A (preds 0): a= b= -> B
--  OUTPUT:   B (preds 2): c=ab br -> C F
--  OUTPUT:   C (preds 1): d=c -> D
--  OUTPUT:   D (preds 1): a=ad br -> B E
--  OUTPUT:   E (preds 1): e=a -> F
--  OUTPUT:   F (preds 3): f=ce ret ->
--  OUTPUT:   G (preds 1): g=h -> F
--  OUTPUT:   H (preds 0): b=b -> G
