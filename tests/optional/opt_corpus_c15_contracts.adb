--  Non-interference corpus (review6/corpus/src/c15_contracts.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Contracts on types used with optionals (compile with -gnata):
--  Dynamic_Predicate on the designated record (sorted range), a
--  Type_Invariant on a private type whose full view contains optionals
--  (a bounded stack), Pre/Post on subprograms that take optional parts,
--  predicate checks on in out parameters that are parts of optionals.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C15_Contracts is

   type Interval is record
      Lo, Hi : Integer;
   end record
     with Dynamic_Predicate => Interval.Lo <= Interval.Hi;

   type Span_Node is record
      Span : Interval;
      Next : null or Span_Node;
   end record
     with Dynamic_Predicate =>
       Span_Node.Next = null or else Span_Node.Span.Hi < Span_Node.Next.Span.Lo;

   subtype Spans is null or Span_Node;

   function Covered (S : Spans) return Natural is
     (if S = null then 0
      else S.Span.Hi - S.Span.Lo + 1 + Covered (S.Next));

   procedure Widen (I : in out Interval; By : Natural) is
   begin
      I.Lo := I.Lo - By;
      I.Hi := I.Hi + By;
   end Widen;

   procedure Add (S : in out Spans; I : Interval)
     with Post => S /= null
   is
   begin
      if S = null or else I.Hi < S.Span.Lo then
         S := Span_Node'(Span => I, Next => S);
      else
         Add (S.Next, I);
      end if;
   end Add;

   package Stacks is
      type Stack is private;
      procedure Push (S : in out Stack; V : Integer)
        with Pre => Size (S) < 4;
      procedure Pop (S : in out Stack; V : out Integer)
        with Pre => Size (S) > 0, Post => Size (S) = Size (S)'Old - 1;
      function Size (S : Stack) return Natural;
      function Top (S : Stack) return Integer with Pre => Size (S) > 0;
   private
      type Cell is record
         V    : Integer;
         Next : null or Cell;
      end record;
      function Depth (C : null or Cell) return Natural is
        (if C = null then 0 else 1 + Depth (C.Next));
      type Stack is record
         Items : null or Cell;
         Count : Natural := 0;
      end record
        with Type_Invariant => Depth (Stack.Items) = Stack.Count;
   end Stacks;

   package body Stacks is
      procedure Push (S : in out Stack; V : Integer) is
      begin
         S.Items := Cell'(V => V, Next => S.Items);
         S.Count := S.Count + 1;
      end Push;

      procedure Pop (S : in out Stack; V : out Integer) is
      begin
         V := S.Items.V;
         S.Items := S.Items.Next;
         S.Count := S.Count - 1;
      end Pop;

      function Size (S : Stack) return Natural is (S.Count);
      function Top (S : Stack) return Integer is (S.Items.V);
   end Stacks;

   type Holder is record
      St   : Stacks.Stack;
      Name : Character;
   end record;

   S  : Spans;
   H  : null or Holder;
   V  : Integer;
begin
   Add (S, (10, 12));
   Add (S, (1, 3));
   Add (S, (20, 29));
   Add (S, (5, 5));
   Put_Line ("covered:" & Covered (S)'Image);
   --  Widen (S.Next.Span, 1) crashes the compiler (repro/r02_pred_inout.adb)
   declare
      Tmp : Interval := S.Next.Span;
   begin
      Widen (Tmp, 1);
      S.Next.Span := Tmp;
   end;
   Put_Line ("widened:" & Covered (S)'Image);
   begin
      S.Next.Next := S.Next.Next.Next;
      Add (S.Next, (7, 8));
      Put_Line ("re-added:" & Covered (S)'Image);
   exception
      when others =>
         Put_Line ("unexpected");
   end;
   S := S.Next;
   Put_Line ("after drop:" & Covered (S)'Image);

   H := Holder'(St => <>, Name => 'h');
   for I in 1 .. 4 loop
      Stacks.Push (H.St, I * I);
   end loop;
   begin
      Stacks.Push (H.St, 99);
   exception
      when others =>
         Put_Line ("precondition stops push of a 5th");
   end;
   Stacks.Pop (H.St, V);
   Put_Line ("popped" & V'Image & " top" & Stacks.Top (H.St)'Image
             & " size" & Stacks.Size (H.St)'Image);
   declare
      Copy : Holder := H;
   begin
      Stacks.Pop (Copy.St, V);
      Stacks.Pop (Copy.St, V);
      H := Copy;
   end;
   Put_Line ("after copy-back size" & Stacks.Size (H.St)'Image);
   while Stacks.Size (H.St) > 0 loop
      Stacks.Pop (H.St, V);
      Put (V'Image);
   end loop;
   New_Line;
   H := null;
   S := null;
end Opt_Corpus_C15_Contracts;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: covered: 17
--  OUTPUT: widened: 19
--  OUTPUT: re-added: 18
--  OUTPUT: after drop: 15
--  OUTPUT: popped 99 top 16 size 4
--  OUTPUT: after copy-back size 2
--  OUTPUT:  4 1

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: covered: 17
--  OUTPUT: widened: 19
--  OUTPUT: re-added: 18
--  OUTPUT: after drop: 15
--  OUTPUT: popped 99 top 16 size 4
--  OUTPUT: after copy-back size 2
--  OUTPUT:  4 1

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: covered: 17
--  OUTPUT: widened: 19
--  OUTPUT: re-added: 18
--  OUTPUT: after drop: 15
--  OUTPUT: popped 99 top 16 size 4
--  OUTPUT: after copy-back size 2
--  OUTPUT:  4 1

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: covered: 17
--  OUTPUT: widened: 19
--  OUTPUT: re-added: 18
--  OUTPUT: after drop: 15
--  OUTPUT: popped 99 top 16 size 4
--  OUTPUT: after copy-back size 2
--  OUTPUT:  4 1
