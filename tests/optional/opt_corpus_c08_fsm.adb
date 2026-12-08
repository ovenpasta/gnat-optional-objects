--  Non-interference corpus (review6/corpus/src/c08_fsm.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  A state machine whose context record holds optional sub-records
--  (current session, pending buffer, history list). Transitions are
--  procedures taking parts of the context by reference; some of them
--  release or replace OTHER parts of the context (siblings), which is
--  legitimate. A protected object counts events.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C08_Fsm is

   type State is (Idle, Connecting, Online, Closing);
   type Event is (Dial, Ack, Data, Hangup, Timeout);

   type Buffer is record
      Bytes : String (1 .. 8) := (others => '.');
      Used  : Natural := 0;
   end record;

   type Session is record
      Id      : Positive;
      Retries : Natural := 0;
      Buf     : null or Buffer;
   end record;

   type Hist is record
      From, To : State;
      Next     : null or Hist;
   end record;

   type Context is record
      S       : State := Idle;
      Sess    : null or Session;
      Pending : null or Buffer;
      Log     : null or Hist;
      Next_Id : Positive := 1;
   end record;

   --  (optional components of protected types are not supported yet)
   protected Stats is
      procedure Record_Event (E : Event);
      function Count return Natural;
   private
      Last : Event := Dial;
      N    : Natural := 0;
   end Stats;

   protected body Stats is
      procedure Record_Event (E : Event) is
      begin
         N := N + 1;
         Last := E;
      end Record_Event;
      function Count return Natural is (N);
   end Stats;

   procedure Append (B : in out Buffer; C : Character) is
   begin
      if B.Used < B.Bytes'Length then
         B.Used := B.Used + 1;
         B.Bytes (B.Used) := C;
      end if;
   end Append;

   procedure Flush (Into : in out Buffer; Pending : in out null or Buffer) is
   begin
      if Pending /= null then
         for I in 1 .. Pending.Used loop
            Append (Into, Pending.Bytes (I));
         end loop;
         Pending := null;
      end if;
   end Flush;

   procedure Retry (S : in out Session; Ctx_Pending : in out null or Buffer)
   is
   begin
      S.Retries := S.Retries + 1;
      if S.Retries > 1 then
         Ctx_Pending := null;
      end if;
   end Retry;

   procedure Step (C : in out Context; E : Event; Ch : Character := ' ') is
      Old : constant State := C.S;
   begin
      Stats.Record_Event (E);
      case C.S is
         when Idle =>
            if E = Dial then
               C.Sess := Session'(Id => C.Next_Id, Retries => 0, Buf => null);
               C.Next_Id := C.Next_Id + 1;
               C.S := Connecting;
            elsif E = Data then
               if C.Pending = null then
                  C.Pending := Buffer'(others => <>);
               end if;
               Append (C.Pending, Ch);
            end if;
         when Connecting =>
            case E is
               when Ack =>
                  C.Sess.Buf := Buffer'(others => <>);
                  Flush (C.Sess.Buf, C.Pending);
                  C.S := Online;
               when Timeout =>
                  Retry (C.Sess, C.Pending);
               when Hangup =>
                  C.Sess := null;
                  C.S := Idle;
               when others => null;
            end case;
         when Online =>
            case E is
               when Data => Append (C.Sess.Buf, Ch);
               when Hangup | Timeout => C.S := Closing;
               when others => null;
            end case;
         when Closing =>
            Put_Line ("  session" & C.Sess.Id'Image & " sent "
                      & C.Sess.Buf.Bytes (1 .. C.Sess.Buf.Used));
            C.Sess := null;
            C.S := Idle;
      end case;
      if Old /= C.S then
         C.Log := Hist'(From => Old, To => C.S, Next => C.Log);
      end if;
   end Step;

   procedure Show_Log (H : null or Hist) is
   begin
      if H /= null then
         Show_Log (H.Next);
         Put (" " & H.From'Image & "->" & H.To'Image);
      end if;
   end Show_Log;

   Ctx : null or Context;
begin
   Ctx := Context'(others => <>);
   Step (Ctx, Data, 'h');
   Step (Ctx, Data, 'i');
   Step (Ctx, Dial);
   Step (Ctx, Ack);
   Step (Ctx, Data, '!');
   Step (Ctx, Hangup);
   Step (Ctx, Timeout);
   Step (Ctx, Data, 'x');
   Step (Ctx, Dial);
   Step (Ctx, Timeout);
   Step (Ctx, Timeout);
   Put_Line ("pending dropped: " & Boolean'Image (Ctx.Pending = null));
   Step (Ctx, Hangup);
   Step (Ctx, Dial);
   Step (Ctx, Ack);
   Step (Ctx, Data, 'z');
   Step (Ctx, Timeout);
   Step (Ctx, Ack);
   Put ("log:");
   Show_Log (Ctx.Log);
   New_Line;
   Put_Line ("state " & Ctx.S'Image & " events" & Stats.Count'Image);
   Ctx.Log := Ctx.Log.Next.Next;
   Ctx := null;
end Opt_Corpus_C08_Fsm;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT:   session 1 sent hi!
--  OUTPUT: pending dropped: TRUE
--  OUTPUT:   session 3 sent z
--  OUTPUT: log: IDLE->CONNECTING CONNECTING->ONLINE ONLINE->CLOSING CLOSING->IDLE IDLE->CONNECTING CONNECTING->IDLE IDLE->CONNECTING CONNECTING->ONLINE ONLINE->CLOSING CLOSING->IDLE
--  OUTPUT: state IDLE events 17

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT:   session 1 sent hi!
--  OUTPUT: pending dropped: TRUE
--  OUTPUT:   session 3 sent z
--  OUTPUT: log: IDLE->CONNECTING CONNECTING->ONLINE ONLINE->CLOSING CLOSING->IDLE IDLE->CONNECTING CONNECTING->IDLE IDLE->CONNECTING CONNECTING->ONLINE ONLINE->CLOSING CLOSING->IDLE
--  OUTPUT: state IDLE events 17

--  TEST: run -gnatX0 -gnatp
--  OUTPUT:   session 1 sent hi!
--  OUTPUT: pending dropped: TRUE
--  OUTPUT:   session 3 sent z
--  OUTPUT: log: IDLE->CONNECTING CONNECTING->ONLINE ONLINE->CLOSING CLOSING->IDLE IDLE->CONNECTING CONNECTING->IDLE IDLE->CONNECTING CONNECTING->ONLINE ONLINE->CLOSING CLOSING->IDLE
--  OUTPUT: state IDLE events 17

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT:   session 1 sent hi!
--  OUTPUT: pending dropped: TRUE
--  OUTPUT:   session 3 sent z
--  OUTPUT: log: IDLE->CONNECTING CONNECTING->ONLINE ONLINE->CLOSING CLOSING->IDLE IDLE->CONNECTING CONNECTING->IDLE IDLE->CONNECTING CONNECTING->ONLINE ONLINE->CLOSING CLOSING->IDLE
--  OUTPUT: state IDLE events 17
