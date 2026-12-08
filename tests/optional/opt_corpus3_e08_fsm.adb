--  Review 8 corpus program (tools/review8/c/src/e08_fsm.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Elevator controller state machine. The controller context holds an
--  optional pending request, an optional queue of further requests, an
--  optional history list of transitions and an optional fault record.
--  Transitions come from a table indexed by (state, event); a scripted
--  event stream is replayed, and the history is replayed again on a fresh
--  controller to check determinism. A snapshot/restore of the whole
--  context is taken in the middle of the run.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E08_Fsm is

   type State is (Idle, Moving_Up, Moving_Down, Doors_Open, Fault);
   type Event is (Call, Arrive, Timer, Door_Block, Reset, Tick);

   type Request is record
      Floor : Integer;
      Prio  : Natural := 0;
      Next  : null or Request;
   end record;
   subtype Req_Queue is null or Request;

   type History_Entry is record
      From, To : State;
      On       : Event;
      Floor    : Integer;
      Next     : null or History_Entry;
   end record;
   subtype History is null or History_Entry;

   type Fault_Info is record
      Code  : Natural;
      Floor : Integer;
      Count : Natural := 1;
   end record;

   type Context is record
      Current  : State := Idle;
      Floor    : Integer := 0;
      Pending  : null or Request;   --  the request being served
      Queue    : Req_Queue;         --  further requests
      Hist     : History;
      Hist_Len : Natural := 0;
      Fault    : null or Fault_Info;
      Ticks    : Natural := 0;
   end record;

   type Action is (None, Start, Stop, Open, Close, Raise_Fault, Clear);

   type Transition is record
      Next : State;
      Act  : Action;
   end record;

   type Table is array (State, Event) of Transition;

   T : constant Table :=
     (Idle =>
        (Call => (Idle, Start), Tick => (Idle, None),
         Door_Block => (Idle, None), Reset => (Idle, Clear),
         Arrive => (Idle, None), Timer => (Idle, None)),
      Moving_Up | Moving_Down =>
        (Arrive => (Doors_Open, Stop), Call => (Idle, None),
         Tick => (Idle, None), Door_Block => (Fault, Raise_Fault),
         Reset => (Idle, Clear), Timer => (Idle, None)),
      Doors_Open =>
        (Timer => (Idle, Close), Door_Block => (Doors_Open, Open),
         Call => (Doors_Open, None), Tick => (Doors_Open, None),
         Reset => (Idle, Clear), Arrive => (Doors_Open, None)),
      Fault =>
        (Reset => (Idle, Clear), others => (Fault, Raise_Fault)));

   procedure Enqueue (Q : in out Req_Queue; R : Request) is
   begin
      if Q = null or else R.Prio > Q.Prio then
         declare
            Old : Req_Queue := Q;
         begin
            Q := R;
            Q.Next := Old;
         end;
      else
         Enqueue (Q.Next, R);
      end if;
   end Enqueue;

   function Queue_Length (Q : Req_Queue) return Natural is
     (if Q = null then 0 else 1 + Queue_Length (Q.Next));

   procedure Record_Transition (C : in out Context; From : State; E : Event) is
   begin
      C.Hist := History_Entry'(From => From, To => C.Current, On => E,
                               Floor => C.Floor, Next => C.Hist);
      C.Hist_Len := C.Hist_Len + 1;
   end Record_Transition;

   procedure Take_Next (C : in out Context) is
   begin
      if C.Queue /= null then
         C.Pending := C.Queue;
         C.Queue := C.Queue.Next;
         C.Pending.Next := null;
      else
         C.Pending := null;
      end if;
   end Take_Next;

   procedure Do_Action (C : in out Context; A : Action) is
   begin
      case A is
         when None | Open =>
            null;
         when Start =>
            if C.Pending = null then
               Take_Next (C);
            end if;
            if C.Pending = null then
               C.Current := Idle;
            elsif C.Pending.Floor > C.Floor then
               C.Current := Moving_Up;
            elsif C.Pending.Floor < C.Floor then
               C.Current := Moving_Down;
            else
               C.Current := Doors_Open;
            end if;
         when Stop =>
            if C.Pending /= null then
               C.Floor := C.Pending.Floor;
               C.Pending := null;
            end if;
         when Close =>
            if C.Queue /= null then
               Take_Next (C);
               Do_Action (C, Start);
            end if;
         when Raise_Fault =>
            if C.Fault = null then
               C.Fault := Fault_Info'(Code => 7, Floor => C.Floor, Count => 1);
            else
               C.Fault.Count := C.Fault.Count + 1;
            end if;
         when Clear =>
            C.Fault := null;
            C.Pending := null;
      end case;
   end Do_Action;

   procedure Step (C : in out Context; E : Event; Floor : Integer := 0) is
      From : constant State := C.Current;
      Tr   : constant Transition := T (C.Current, E);
   begin
      if E = Call then
         Enqueue (C.Queue, (Floor => Floor, Prio => abs (Floor - C.Floor),
                            Next => null));
      end if;
      C.Current := Tr.Next;
      Do_Action (C, Tr.Act);
      if E = Tick then
         C.Ticks := C.Ticks + 1;
      end if;
      if From /= C.Current or else Tr.Act /= None then
         Record_Transition (C, From, E);
      end if;
   end Step;

   procedure Show (C : Context; Label : String) is
   begin
      Put (Label & ": " & C.Current'Image & " floor" & C.Floor'Image &
           " queue" & Queue_Length (C.Queue)'Image);
      if C.Pending /= null then
         Put (" pending" & C.Pending.Floor'Image);
      end if;
      if C.Fault /= null then
         Put (" fault" & C.Fault.Code'Image & " x" & C.Fault.Count'Image);
      end if;
      Put_Line (" hist" & C.Hist_Len'Image);
   end Show;

   procedure Print_History (H : History) is
   begin
      if H /= null then
         Print_History (H.Next);
         Put_Line ("  " & H.From'Image & " -" & H.On'Image & "-> " &
                   H.To'Image & " @" & H.Floor'Image);
      end if;
   end Print_History;

   function Reverse_History (H : History) return History is
      Cur    : History := H;
      Result : History;
   begin
      while Cur /= null loop
         Result := History_Entry'(From => Cur.From, To => Cur.To,
                                  On => Cur.On, Floor => Cur.Floor,
                                  Next => Result);
         Cur := Cur.Next;
      end loop;
      return Result;
   end Reverse_History;

   type Scripted is record
      E : Event;
      F : Integer;
   end record;
   type Script is array (Positive range <>) of Scripted;

   S : constant Script :=
     ((Call, 5), (Call, 2), (Tick, 0), (Arrive, 0), (Timer, 0),
      (Arrive, 0), (Door_Block, 0), (Timer, 0), (Call, -1), (Call, 3),
      (Door_Block, 0), (Tick, 0), (Reset, 0), (Call, 3), (Arrive, 0),
      (Timer, 0), (Arrive, 0), (Timer, 0), (Tick, 0));

   C, Saved, Replay : Context;
begin
   for I in S'Range loop
      Step (C, S (I).E, S (I).F);
      if I = 8 then
         Saved := C;
         Show (Saved, "snapshot");
      end if;
   end loop;
   Show (C, "final");
   Put_Line ("history:");
   Print_History (C.Hist);

   --  restore the snapshot and continue differently
   C := Saved;
   Show (C, "restored");
   Step (C, Reset);
   Step (C, Call, 10);
   Step (C, Arrive);
   Show (C, "after restore");

   --  replay the original history's events on a fresh controller
   declare
      H   : History := Reverse_History (Saved.Hist);
      Cur : History := H;
   begin
      while Cur /= null loop
         Step (Replay, Cur.On, (if Cur.On = Call then Cur.Floor + 1 else 0));
         Cur := Cur.Next;
      end loop;
      Show (Replay, "replay");
      H := null;
   end;
   Put_Line ("snapshot unchanged hist" & Saved.Hist_Len'Image &
             " queue" & Queue_Length (Saved.Queue)'Image);
end Opt_Corpus3_E08_Fsm;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: snapshot: IDLE floor 0 queue 1 pending 5 hist 2
--  OUTPUT: final: IDLE floor 3 queue 1 pending 2 hist 10
--  OUTPUT: history:
--  OUTPUT:   IDLE -CALL-> MOVING_UP @ 0
--  OUTPUT:   MOVING_UP -CALL-> IDLE @ 0
--  OUTPUT:   IDLE -CALL-> MOVING_UP @ 0
--  OUTPUT:   MOVING_UP -CALL-> IDLE @ 0
--  OUTPUT:   IDLE -RESET-> IDLE @ 0
--  OUTPUT:   IDLE -CALL-> MOVING_UP @ 0
--  OUTPUT:   MOVING_UP -ARRIVE-> DOORS_OPEN @ 3
--  OUTPUT:   DOORS_OPEN -TIMER-> DOORS_OPEN @ 3
--  OUTPUT:   DOORS_OPEN -TIMER-> MOVING_DOWN @ 3
--  OUTPUT:   MOVING_DOWN -TICK-> IDLE @ 3
--  OUTPUT: restored: IDLE floor 0 queue 1 pending 5 hist 2
--  OUTPUT: after restore: DOORS_OPEN floor 10 queue 1 hist 5
--  OUTPUT: replay: IDLE floor 0 queue 1 pending 1 hist 2
--  OUTPUT: snapshot unchanged hist 2 queue 1

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: snapshot: IDLE floor 0 queue 1 pending 5 hist 2
--  OUTPUT: final: IDLE floor 3 queue 1 pending 2 hist 10
--  OUTPUT: history:
--  OUTPUT:   IDLE -CALL-> MOVING_UP @ 0
--  OUTPUT:   MOVING_UP -CALL-> IDLE @ 0
--  OUTPUT:   IDLE -CALL-> MOVING_UP @ 0
--  OUTPUT:   MOVING_UP -CALL-> IDLE @ 0
--  OUTPUT:   IDLE -RESET-> IDLE @ 0
--  OUTPUT:   IDLE -CALL-> MOVING_UP @ 0
--  OUTPUT:   MOVING_UP -ARRIVE-> DOORS_OPEN @ 3
--  OUTPUT:   DOORS_OPEN -TIMER-> DOORS_OPEN @ 3
--  OUTPUT:   DOORS_OPEN -TIMER-> MOVING_DOWN @ 3
--  OUTPUT:   MOVING_DOWN -TICK-> IDLE @ 3
--  OUTPUT: restored: IDLE floor 0 queue 1 pending 5 hist 2
--  OUTPUT: after restore: DOORS_OPEN floor 10 queue 1 hist 5
--  OUTPUT: replay: IDLE floor 0 queue 1 pending 1 hist 2
--  OUTPUT: snapshot unchanged hist 2 queue 1
