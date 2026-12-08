--  Review 8 corpus program (tools/review8/c/src/e13_generics.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  User generics instantiated with types that have optional parts and
--  with optional subtypes themselves: a generic sort over arrays, a
--  generic bounded stack package and a generic circular queue package,
--  a generic tree walk with formal subprograms, a generic fold over
--  optional lists via formal accessors, a generic swap, and nested
--  instantiations (a stack of queues). The generics are declared before
--  any `null or` (no null inclusion inside generic units).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E13_Generics is

   ----------------------------------------------------------------
   --  generic units

   generic
      type Element is private;
      type Index is range <>;
      type Arr is array (Index range <>) of Element;
      with function "<" (L, R : Element) return Boolean is <>;
   procedure Gen_Sort (A : in out Arr);

   procedure Gen_Sort (A : in out Arr) is
   begin
      for I in A'Range loop
         declare
            Min : Index := I;
         begin
            for J in I + 1 .. A'Last loop
               if A (J) < A (Min) then
                  Min := J;
               end if;
            end loop;
            if Min /= I then
               declare
                  Tmp : constant Element := A (I);
               begin
                  A (I) := A (Min);
                  A (Min) := Tmp;
               end;
            end if;
         end;
      end loop;
   end Gen_Sort;

   generic
      type Element is private;
      Capacity : Positive;
   package Gen_Stack is
      type Stack is private;
      procedure Push (S : in out Stack; E : Element);
      procedure Pop (S : in out Stack; E : out Element);
      function Top (S : Stack) return Element;
      function Depth (S : Stack) return Natural;
      Overflow, Underflow : exception;
   private
      type Elem_Array is array (1 .. Capacity) of Element;
      type Stack is record
         Items : Elem_Array;
         Count : Natural := 0;
      end record;
   end Gen_Stack;

   package body Gen_Stack is
      procedure Push (S : in out Stack; E : Element) is
      begin
         if S.Count = Capacity then
            raise Overflow;
         end if;
         S.Count := S.Count + 1;
         S.Items (S.Count) := E;
      end Push;

      procedure Pop (S : in out Stack; E : out Element) is
      begin
         if S.Count = 0 then
            raise Underflow;
         end if;
         E := S.Items (S.Count);
         S.Count := S.Count - 1;
      end Pop;

      function Top (S : Stack) return Element is (S.Items (S.Count));
      function Depth (S : Stack) return Natural is (S.Count);
   end Gen_Stack;

   generic
      type Element is private;
      Size : Positive;
   package Gen_Queue is
      type Queue is private;
      procedure Put (Q : in out Queue; E : Element);
      procedure Get (Q : in out Queue; E : out Element);
      function Length (Q : Queue) return Natural;
      generic
         with procedure Visit (E : Element);
      procedure Iterate (Q : Queue);
   private
      type Elem_Array is array (0 .. Size - 1) of Element;
      type Queue is record
         Items       : Elem_Array;
         Head, Count : Natural := 0;
      end record;
   end Gen_Queue;

   package body Gen_Queue is
      procedure Put (Q : in out Queue; E : Element) is
      begin
         Q.Items ((Q.Head + Q.Count) mod Size) := E;
         if Q.Count = Size then
            Q.Head := (Q.Head + 1) mod Size;   --  overwrite the oldest
         else
            Q.Count := Q.Count + 1;
         end if;
      end Put;

      procedure Get (Q : in out Queue; E : out Element) is
      begin
         E := Q.Items (Q.Head);
         Q.Head := (Q.Head + 1) mod Size;
         Q.Count := Q.Count - 1;
      end Get;

      function Length (Q : Queue) return Natural is (Q.Count);

      procedure Iterate (Q : Queue) is
      begin
         for I in 0 .. Q.Count - 1 loop
            Visit (Q.Items ((Q.Head + I) mod Size));
         end loop;
      end Iterate;
   end Gen_Queue;

   --  a generic in-order walk over any binary tree representation

   generic
      type Tree is private;
      type Payload is private;
      with function Is_Empty (T : Tree) return Boolean;
      with function Left (T : Tree) return Tree;
      with function Right (T : Tree) return Tree;
      with function Data (T : Tree) return Payload;
      with procedure Visit (P : Payload; Depth : Natural);
   procedure Gen_Walk (T : Tree; Depth : Natural := 0);

   procedure Gen_Walk (T : Tree; Depth : Natural := 0) is
   begin
      if not Is_Empty (T) then
         Gen_Walk (Left (T), Depth + 1);
         Visit (Data (T), Depth);
         Gen_Walk (Right (T), Depth + 1);
      end if;
   end Gen_Walk;

   --  a generic fold over a linked list given through accessors

   generic
      type List is private;
      type Item is private;
      type Acc is private;
      with function At_End (L : List) return Boolean;
      with function Head (L : List) return Item;
      with function Tail (L : List) return List;
      with function Combine (A : Acc; I : Item) return Acc;
   function Gen_Fold (L : List; Init : Acc) return Acc;

   function Gen_Fold (L : List; Init : Acc) return Acc is
      Cur    : List := L;
      Result : Acc := Init;
   begin
      while not At_End (Cur) loop
         Result := Combine (Result, Head (Cur));
         Cur := Tail (Cur);
      end loop;
      return Result;
   end Gen_Fold;

   generic
      type T is private;
   procedure Gen_Swap (A, B : in out T);

   procedure Gen_Swap (A, B : in out T) is
      Tmp : constant T := A;
   begin
      A := B;
      B := Tmp;
   end Gen_Swap;

   ----------------------------------------------------------------
   --  types with optional parts

   type Tag is record
      Label : Character;
      Next  : null or Tag;
   end record;

   subtype Tags is null or Tag;

   type Job is record
      Prio : Integer;
      Name : String (1 .. 4);
      Tg   : Tags;
   end record;

   type Job_Array is array (Positive range <>) of Job;

   function "<" (L, R : Job) return Boolean is
     (L.Prio < R.Prio or else (L.Prio = R.Prio and then L.Name < R.Name));

   function Tag_String (T : Tags) return String is
     (if T = null then "" else T.Label & Tag_String (T.Next));

   function Img (J : Job) return String is
     (J.Name & "(" & J.Prio'Image & " " & Tag_String (J.Tg) & ")");

   type Node is record
      Key         : Integer;
      Left, Right : null or Node;
   end record;

   subtype BST is null or Node;

   procedure Insert (T : in out BST; K : Integer) is
   begin
      if T = null then
         T := Node'(K, null, null);
      elsif K < T.Key then
         Insert (T.Left, K);
      else
         Insert (T.Right, K);
      end if;
   end Insert;

   function Is_Empty (T : BST) return Boolean is (T = null);
   function Left (T : BST) return BST is (T.Left);
   function Right (T : BST) return BST is (T.Right);
   function Key (T : BST) return Integer is (T.Key);

   procedure Show_Key (K : Integer; Depth : Natural) is
   begin
      Put (" " & (1 .. Depth => '.') & K'Image);
   end Show_Key;

   function At_End (T : Tags) return Boolean is (T = null);
   function Head (T : Tags) return Character is (T.Label);
   function Tail (T : Tags) return Tags is (T.Next);
   function Count_Vowels (N : Natural; C : Character) return Natural is
     (N + (if C in 'a' | 'e' | 'i' | 'o' | 'u' then 1 else 0));
   function Append_Upper (S : Tags; C : Character) return Tags is
     (Tag'(Label => Character'Val (Character'Pos (C) - 32), Next => S));

   ----------------------------------------------------------------
   --  instantiations

   procedure Sort_Jobs is new Gen_Sort (Job, Positive, Job_Array);

   package Job_Stacks is new Gen_Stack (Job, 8);
   package Tree_Stacks is new Gen_Stack (BST, 4);       --  optional subtype
   package Tag_Queues is new Gen_Queue (Tags, 3);       --  optional subtype
   package Queue_Stacks is new Gen_Stack (Tag_Queues.Queue, 3);   --  nested

   procedure Walk_Keys is new Gen_Walk (BST, Integer, Is_Empty, Left, Right, Key, Show_Key);
   function Vowels is new Gen_Fold (Tags, Character, Natural, At_End, Head, Tail, Count_Vowels);
   function Reverse_Upper is new Gen_Fold (Tags, Character, Tags, At_End, Head, Tail, Append_Upper);
   procedure Swap_Jobs is new Gen_Swap (Job);
   procedure Swap_Trees is new Gen_Swap (BST);

   function Make_Tags (S : String) return Tags is
     (if S'Length = 0 then null
      else Tag'(Label => S (S'First), Next => Make_Tags (S (S'First + 1 .. S'Last))));

   procedure Print_Tags (T : Tags) is
   begin
      Put (" [" & Tag_String (T) & "]");
   end Print_Tags;
   procedure Print_Queue is new Tag_Queues.Iterate (Print_Tags);

   Jobs : Job_Array :=
     ((3, "back", Make_Tags ("io")), (1, "boot", Make_Tags ("sys")),
      (2, "mail", null), (3, "auth", Make_Tags ("net")), (0, "idle", Make_Tags ("z")));

   JS : Job_Stacks.Stack;
   TS : Tree_Stacks.Stack;
   Q  : Tag_Queues.Queue;
   QS : Queue_Stacks.Stack;
   T1, T2 : BST;
   J  : Job;
begin
   Sort_Jobs (Jobs);
   Put ("sorted:");
   for X of Jobs loop
      Put (" " & Img (X));
   end loop;
   New_Line;

   for X of Jobs loop
      Job_Stacks.Push (JS, X);
   end loop;
   Jobs (1).Tg := Make_Tags ("changed");     --  the stack holds copies
   Job_Stacks.Pop (JS, J);
   Put_Line ("popped " & Img (J) & " depth" & Job_Stacks.Depth (JS)'Image
             & " top " & Img (Job_Stacks.Top (JS)));
   begin
      for I in 1 .. 10 loop
         Job_Stacks.Push (JS, J);
      end loop;
   exception
      when Job_Stacks.Overflow =>
         Put_Line ("stack overflow at depth" & Job_Stacks.Depth (JS)'Image);
   end;

   for K of Job_Array'(Jobs) loop
      Insert (T1, K.Prio * 10 + K.Name'Length);
   end loop;
   for K in 1 .. 5 loop
      Insert (T2, K * 7 mod 11);
   end loop;
   Put ("walk t1:"); Walk_Keys (T1); New_Line;
   Put ("walk t2:"); Walk_Keys (T2); New_Line;

   Tree_Stacks.Push (TS, T1);
   Tree_Stacks.Push (TS, T2);
   Insert (T1, 99);                           --  copy semantics
   Tree_Stacks.Push (TS, T1.Left);
   Tree_Stacks.Pop (TS, T2);
   Put ("popped subtree:"); Walk_Keys (T2); New_Line;
   Put ("top tree:"); Walk_Keys (Tree_Stacks.Top (TS)); New_Line;

   Swap_Trees (T1, T2);
   Put ("swapped t1:"); Walk_Keys (T1); New_Line;
   Swap_Jobs (Jobs (1), Jobs (5));
   Put_Line ("swapped jobs: " & Img (Jobs (1)) & " " & Img (Jobs (5)));

   for W of Job_Array'(Jobs) loop
      Tag_Queues.Put (Q, W.Tg);
   end loop;
   Put ("queue (cap 3):"); Print_Queue (Q); New_Line;
   Queue_Stacks.Push (QS, Q);
   declare
      Got : Tags;
   begin
      Tag_Queues.Get (Q, Got);
      Put_Line ("got" & " [" & Tag_String (Got) & "] left" & Tag_Queues.Length (Q)'Image);
      Tag_Queues.Put (Q, Make_Tags ("new"));
      Queue_Stacks.Push (QS, Q);
   end;
   declare
      Q2 : Tag_Queues.Queue;
   begin
      Queue_Stacks.Pop (QS, Q2);
      Put ("latest queue:"); Print_Queue (Q2); New_Line;
      Queue_Stacks.Pop (QS, Q2);
      Put ("first queue:"); Print_Queue (Q2); New_Line;
   end;

   declare
      Words : constant Tags := Make_Tags ("generic optional objects");
   begin
      Put_Line ("vowels" & Vowels (Words, 0)'Image
                & " reversed upper " & Tag_String (Reverse_Upper (Make_Tags ("abc"), null)));
   end;
end Opt_Corpus3_E13_Generics;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: sorted: idle( 0 z) boot( 1 sys) mail( 2 ) auth( 3 net) back( 3 io)
--  OUTPUT: popped back( 3 io) depth 4 top auth( 3 net)
--  OUTPUT: stack overflow at depth 8
--  OUTPUT: walk t1:  4 . 14 .. 24 ... 34 .... 34
--  OUTPUT: walk t2: .. 2 . 3 .. 6  7 . 10
--  OUTPUT: popped subtree:
--  OUTPUT: top tree: .. 2 . 3 .. 6  7 . 10
--  OUTPUT: swapped t1:
--  OUTPUT: swapped jobs: back( 3 io) idle( 0 changed)
--  OUTPUT: queue (cap 3): [] [net] [changed]
--  OUTPUT: got [] left 2
--  OUTPUT: latest queue: [net] [changed] [new]
--  OUTPUT: first queue: [] [net] [changed]
--  OUTPUT: vowels 9 reversed upper CBA

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: sorted: idle( 0 z) boot( 1 sys) mail( 2 ) auth( 3 net) back( 3 io)
--  OUTPUT: popped back( 3 io) depth 4 top auth( 3 net)
--  OUTPUT: stack overflow at depth 8
--  OUTPUT: walk t1:  4 . 14 .. 24 ... 34 .... 34
--  OUTPUT: walk t2: .. 2 . 3 .. 6  7 . 10
--  OUTPUT: popped subtree:
--  OUTPUT: top tree: .. 2 . 3 .. 6  7 . 10
--  OUTPUT: swapped t1:
--  OUTPUT: swapped jobs: back( 3 io) idle( 0 changed)
--  OUTPUT: queue (cap 3): [] [net] [changed]
--  OUTPUT: got [] left 2
--  OUTPUT: latest queue: [net] [changed] [new]
--  OUTPUT: first queue: [] [net] [changed]
--  OUTPUT: vowels 9 reversed upper CBA
