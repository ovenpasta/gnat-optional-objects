--  Review 8 corpus program (tools/review8/c/src/e35_two_stacks.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  A FIFO queue made of two optional stacks (inbox / outbox), holding
--  message records with an optional attachment. Transfer pops from the
--  inbox and pushes onto the outbox when the outbox is empty. Also: a
--  bounded "undo" stack trimmed from the bottom, a stack copy/compare,
--  peeking into the top element, modifying the top in place, and
--  interleaved workloads with a checksum.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E35_Two_Stacks is

   type Attachment is record
      Size : Natural;
      Kind : Character;
   end record;

   type Message is record
      Seq    : Positive;
      Body_V : Integer;
      Att    : null or Attachment;
   end record;

   type Stack_Node is record
      Item  : Message;
      Below : null or Stack_Node;
   end record;
   subtype Stack is null or Stack_Node;

   type Queue is record
      Inbox, Outbox : Stack;
      Length        : Natural := 0;
   end record;

   Empty_Queue : exception;

   procedure Push (S : in out Stack; M : Message) is
   begin
      S := Stack_Node'(Item => M, Below => S);
   end Push;

   procedure Pop (S : in out Stack; M : out Message) is
   begin
      M := S.Item;
      S := S.Below;
   end Pop;

   function Depth (S : Stack) return Natural is
     (if S = null then 0 else 1 + Depth (S.Below));

   procedure Transfer (Q : in out Queue) is
      M : Message;
   begin
      if Q.Outbox = null then
         while Q.Inbox /= null loop
            Pop (Q.Inbox, M);
            Push (Q.Outbox, M);
         end loop;
      end if;
   end Transfer;

   procedure Enqueue (Q : in out Queue; M : Message) is
   begin
      Push (Q.Inbox, M);
      Q.Length := Q.Length + 1;
   end Enqueue;

   procedure Dequeue (Q : in out Queue; M : out Message) is
   begin
      Transfer (Q);
      if Q.Outbox = null then
         raise Empty_Queue;
      end if;
      Pop (Q.Outbox, M);
      Q.Length := Q.Length - 1;
   end Dequeue;

   function Front (Q : in out Queue) return Message is
   begin
      Transfer (Q);
      if Q.Outbox = null then
         raise Empty_Queue;
      end if;
      return Q.Outbox.Item;
   end Front;

   procedure Touch_Front (Q : in out Queue; Delta_V : Integer) is
   begin
      Transfer (Q);
      Q.Outbox.Item.Body_V := Q.Outbox.Item.Body_V + Delta_V;
      if Q.Outbox.Item.Att = null then
         Q.Outbox.Item.Att := Attachment'(Size => 0, Kind => 't');
      else
         Q.Outbox.Item.Att.Size := Q.Outbox.Item.Att.Size + 1;
      end if;
   end Touch_Front;

   --  bounded stack: drop the bottom element when too deep
   procedure Drop_Bottom (S : in out Stack) is
   begin
      if S = null then
         return;
      elsif S.Below = null then
         S := null;
      else
         Drop_Bottom (S.Below);
      end if;
   end Drop_Bottom;

   procedure Bounded_Push (S : in out Stack; M : Message; Max : Positive) is
   begin
      Push (S, M);
      if Depth (S) > Max then
         Drop_Bottom (S);
      end if;
   end Bounded_Push;

   function Mk (Seq : Positive; V : Integer) return Message is
     (Seq => Seq, Body_V => V,
      Att => (if Seq mod 3 = 0 then Attachment'(Size => Seq * 10, Kind => 'f')
              else null));

   Q      : Queue;
   M      : Message;
   Sum    : Integer := 0;
   Seq    : Positive := 1;
   Undo   : Stack;
   Copy_Q : Queue;
begin
   for I in 1 .. 5 loop
      Enqueue (Q, Mk (Seq, I * I));
      Seq := Seq + 1;
   end loop;
   Put_Line ("len" & Q.Length'Image & " in" & Depth (Q.Inbox)'Image &
             " out" & Depth (Q.Outbox)'Image);
   Put_Line ("front" & Front (Q).Seq'Image & " in" & Depth (Q.Inbox)'Image &
             " out" & Depth (Q.Outbox)'Image);
   Touch_Front (Q, 100);
   Touch_Front (Q, 100);
   Copy_Q := Q;

   for Round in 1 .. 6 loop
      for K in 1 .. Round mod 3 + 1 loop
         Enqueue (Q, Mk (Seq, Round * 10 + K));
         Seq := Seq + 1;
      end loop;
      for K in 1 .. 2 loop
         begin
            Dequeue (Q, M);
            Sum := Sum + M.Body_V;
            Put (" " & M.Seq'Image & ":" & M.Body_V'Image &
                 (if M.Att /= null then "+" & M.Att.Kind &
                    M.Att.Size'Image else ""));
            Bounded_Push (Undo, M, 4);
         exception
            when Empty_Queue =>
               Put (" <empty>");
         end;
      end loop;
      New_Line;
   end loop;
   Put_Line ("sum" & Sum'Image & " len" & Q.Length'Image &
             " undo depth" & Depth (Undo)'Image);

   Put ("undo:");
   while Undo /= null loop
      Pop (Undo, M);
      Put (M.Seq'Image);
   end loop;
   New_Line;

   Put ("drain:");
   loop
      Dequeue (Q, M);
      Put (M.Seq'Image);
   end loop;
exception
   when Empty_Queue =>
      New_Line;
      Put_Line ("queue empty, len" & Q.Length'Image);
      Put ("copy:");
      while Copy_Q.Length > 0 loop
         Dequeue (Copy_Q, M);
         Put (M.Seq'Image & "/" & M.Body_V'Image);
      end loop;
      New_Line;
end Opt_Corpus3_E35_Two_Stacks;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: len 5 in 5 out 0
--  OUTPUT: front 1 in 0 out 5
--  OUTPUT:   1: 201+t 1  2: 4
--  OUTPUT:   3: 9+f 30  4: 16
--  OUTPUT:   5: 25  6: 11+f 60
--  OUTPUT:   7: 12  8: 21
--  OUTPUT:   9: 22+f 90  10: 23
--  OUTPUT:   11: 31  12: 41+f 120
--  OUTPUT: sum 416 len 5 undo depth 4
--  OUTPUT: undo: 12 11 10 9
--  OUTPUT: drain: 13 14 15 16 17
--  OUTPUT: queue empty, len 0
--  OUTPUT: copy: 1/ 201 2/ 4 3/ 9 4/ 16 5/ 25

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: len 5 in 5 out 0
--  OUTPUT: front 1 in 0 out 5
--  OUTPUT:   1: 201+t 1  2: 4
--  OUTPUT:   3: 9+f 30  4: 16
--  OUTPUT:   5: 25  6: 11+f 60
--  OUTPUT:   7: 12  8: 21
--  OUTPUT:   9: 22+f 90  10: 23
--  OUTPUT:   11: 31  12: 41+f 120
--  OUTPUT: sum 416 len 5 undo depth 4
--  OUTPUT: undo: 12 11 10 9
--  OUTPUT: drain: 13 14 15 16 17
--  OUTPUT: queue empty, len 0
--  OUTPUT: copy: 1/ 201 2/ 4 3/ 9 4/ 16 5/ 25
