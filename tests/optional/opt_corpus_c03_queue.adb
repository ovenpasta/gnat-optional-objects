--  Non-interference corpus (review6/corpus/src/c03_queue.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Stack and queue implemented with optional cells; functional updates of
--  the form X := F (X), X := F (X.Next), X.Next := G (X.Next.Next),
--  aggregates that reuse parts of the target.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C03_Queue is

   type Item is record
      Id    : Natural;
      Label : String (1 .. 4);
   end record;

   type Cell is record
      Data : Item;
      Next : null or Cell;
   end record;

   subtype Chain is null or Cell;

   type Queue is record
      Front : Chain;
      Size  : Natural := 0;
   end record;

   -- functional stack ---------------------------------------------------

   function Push (S : Chain; I : Item) return Chain is
     (Cell'(Data => I, Next => S));

   function Pop (S : Chain) return Chain is (S.Next);

   function Top (S : Chain) return Item is (S.Data);

   function Drop (S : Chain; N : Natural) return Chain is
     (if N = 0 or else S = null then S else Drop (S.Next, N - 1));

   function Bump_Ids (S : Chain) return Chain is
     (if S = null then null
      else Cell'(Data => (S.Data.Id + 100, S.Data.Label),
                 Next => Bump_Ids (S.Next)));

   -- queue ---------------------------------------------------------------

   procedure Enqueue (Q : in out Queue; I : Item) is
      procedure Add (C : in out Chain) is
      begin
         if C = null then
            C := Cell'(Data => I, Next => null);
         else
            Add (C.Next);
         end if;
      end Add;
   begin
      Add (Q.Front);
      Q.Size := Q.Size + 1;
   end Enqueue;

   procedure Dequeue (Q : in out Queue; I : out Item) is
   begin
      I := Q.Front.Data;
      Q.Front := Q.Front.Next;
      Q.Size := Q.Size - 1;
   end Dequeue;

   procedure Show (Title : String; C : Chain) is
   begin
      if Title /= "" then Put (Title & ":"); end if;
      if C /= null then
         Put (" " & C.Data.Label & C.Data.Id'Image);
         Show ("", C.Next);
      else
         New_Line;
      end if;
   end Show;

   S  : Chain;
   Q  : null or Queue;
   It : Item;
begin
   S := Push (S, (1, "aaaa"));
   S := Push (S, (2, "bbbb"));
   S := Push (S, (3, "cccc"));
   S := Push (S, (4, "dddd"));
   Show ("stack", S);
   S := Pop (S);
   Put_Line ("top: " & Top (S).Label);
   S := Bump_Ids (S);
   Show ("bumped", S);
   S := Drop (S, 1);
   Show ("dropped", S);
   S.Next := Bump_Ids (S.Next);
   Show ("bump tail", S);
   S := Push (Bump_Ids (S), Top (S.Next));
   Show ("push top", S);
   S.Next := Drop (S.Next.Next, 0);
   Show ("skip", S);
   S := Cell'(Data => S.Data, Next => S.Next.Next);
   Show ("rebuild", S);
   S := Pop (S);
   Show ("empty", S);

   Q := Queue'(Front => null, Size => 0);
   for I in 1 .. 5 loop
      Enqueue (Q, (I, "q" & Character'Val (48 + I) & "xx"));
   end loop;
   Dequeue (Q, It);
   Put_Line ("dequeued " & It.Label & " size" & Q.Size'Image);
   Dequeue (Q, It);
   Enqueue (Q, It);
   Show ("queue", Q.Front);
   while Q.Size > 0 loop
      Dequeue (Q, It);
      Put (It.Id'Image);
   end loop;
   New_Line;
   Put_Line ("front null: " & Boolean'Image (Q.Front = null));
   Q := null;
end Opt_Corpus_C03_Queue;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: stack: dddd 4 cccc 3 bbbb 2 aaaa 1
--  OUTPUT: top: cccc
--  OUTPUT: bumped: cccc 103 bbbb 102 aaaa 101
--  OUTPUT: dropped: bbbb 102 aaaa 101
--  OUTPUT: bump tail: bbbb 102 aaaa 201
--  OUTPUT: push top: aaaa 201 bbbb 202 aaaa 301
--  OUTPUT: skip: aaaa 201 aaaa 301
--  OUTPUT: rebuild: aaaa 201
--  OUTPUT: empty:
--  OUTPUT: dequeued q1xx size 4
--  OUTPUT: queue: q3xx 3 q4xx 4 q5xx 5 q2xx 2
--  OUTPUT:  3 4 5 2
--  OUTPUT: front null: TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: stack: dddd 4 cccc 3 bbbb 2 aaaa 1
--  OUTPUT: top: cccc
--  OUTPUT: bumped: cccc 103 bbbb 102 aaaa 101
--  OUTPUT: dropped: bbbb 102 aaaa 101
--  OUTPUT: bump tail: bbbb 102 aaaa 201
--  OUTPUT: push top: aaaa 201 bbbb 202 aaaa 301
--  OUTPUT: skip: aaaa 201 aaaa 301
--  OUTPUT: rebuild: aaaa 201
--  OUTPUT: empty:
--  OUTPUT: dequeued q1xx size 4
--  OUTPUT: queue: q3xx 3 q4xx 4 q5xx 5 q2xx 2
--  OUTPUT:  3 4 5 2
--  OUTPUT: front null: TRUE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: stack: dddd 4 cccc 3 bbbb 2 aaaa 1
--  OUTPUT: top: cccc
--  OUTPUT: bumped: cccc 103 bbbb 102 aaaa 101
--  OUTPUT: dropped: bbbb 102 aaaa 101
--  OUTPUT: bump tail: bbbb 102 aaaa 201
--  OUTPUT: push top: aaaa 201 bbbb 202 aaaa 301
--  OUTPUT: skip: aaaa 201 aaaa 301
--  OUTPUT: rebuild: aaaa 201
--  OUTPUT: empty:
--  OUTPUT: dequeued q1xx size 4
--  OUTPUT: queue: q3xx 3 q4xx 4 q5xx 5 q2xx 2
--  OUTPUT:  3 4 5 2
--  OUTPUT: front null: TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: stack: dddd 4 cccc 3 bbbb 2 aaaa 1
--  OUTPUT: top: cccc
--  OUTPUT: bumped: cccc 103 bbbb 102 aaaa 101
--  OUTPUT: dropped: bbbb 102 aaaa 101
--  OUTPUT: bump tail: bbbb 102 aaaa 201
--  OUTPUT: push top: aaaa 201 bbbb 202 aaaa 301
--  OUTPUT: skip: aaaa 201 aaaa 301
--  OUTPUT: rebuild: aaaa 201
--  OUTPUT: empty:
--  OUTPUT: dequeued q1xx size 4
--  OUTPUT: queue: q3xx 3 q4xx 4 q5xx 5 q2xx 2
--  OUTPUT:  3 4 5 2
--  OUTPUT: front null: TRUE
