--  Corpus 2 (tools/review7/c/src/d26_event_sim.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Deterministic discrete-event simulation of a small bank: a time-ordered
--  optional event list (insert in order, pop the head), customers carry an
--  optional chain of errands; tellers are an array of records with an
--  optional "current customer" component and an optional FIFO queue held
--  as front/back lists (back reversed when the front is empty).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D26_Event_Sim is

   type Errand is record
      Minutes : Positive;
      Next    : null or Errand;
   end record;

   subtype Opt_Errand is null or Errand;

   type Customer is record
      Id      : Positive;
      Arrived : Natural;
      Todo    : null or Errand;
   end record;

   type Cust_Node is record
      C    : Customer;
      Next : null or Cust_Node;
   end record;
   subtype Cust_List is null or Cust_Node;

   type Event_Kind is (Arrival, Departure);

   type Event is record
      Time   : Natural;
      Kind   : Event_Kind;
      Teller : Natural := 0;
      Who    : null or Customer;   --  for arrivals
      Next   : null or Event;
   end record;
   subtype Agenda is null or Event;

   type Queue is record
      Front, Back : Cust_List;
      Length      : Natural := 0;
   end record;

   type Teller is record
      Busy_Until : Natural := 0;
      Current    : null or Customer;
      Served     : Natural := 0;
      Busy_Time  : Natural := 0;
   end record;

   Tellers : array (1 .. 2) of Teller;
   Line    : Queue;
   Events  : Agenda;
   Now     : Natural := 0;
   Total_Wait, Max_Wait, Done : Natural := 0;

   procedure Schedule (A : in out Agenda; E : Event) is
   begin
      if A = null or else E.Time < A.Time then
         A := (E with delta Next => A);
      else
         Schedule (A.Next, E);
      end if;
   end Schedule;

   procedure Pop (A : in out Agenda; E : out Event) is
   begin
      E := A;
      E.Next := null;
      A := A.Next;
   end Pop;

   procedure Enqueue (Q : in out Queue; C : Customer) is
   begin
      Q.Back := Cust_Node'(C, Q.Back);
      Q.Length := Q.Length + 1;
   end Enqueue;

   procedure Dequeue (Q : in out Queue; C : out Customer) is
   begin
      if Q.Front = null then
         while Q.Back /= null loop
            Q.Front := Cust_Node'(Q.Back.C, Q.Front);
            Q.Back := Q.Back.Next;
         end loop;
      end if;
      C := Q.Front.C;
      Q.Front := Q.Front.Next;
      Q.Length := Q.Length - 1;
   end Dequeue;

   function Service_Time (E : null or Errand) return Natural is
     (if E = null then 0 else E.Minutes + Service_Time (E.Next));

   procedure Start_Service (T : Positive; C : Customer) is
      W : constant Natural := Now - C.Arrived;
      D : constant Natural := Service_Time (C.Todo);
   begin
      Total_Wait := Total_Wait + W;
      Max_Wait := Natural'Max (Max_Wait, W);
      Tellers (T).Current := C;
      Tellers (T).Busy_Until := Now + D;
      Tellers (T).Busy_Time := Tellers (T).Busy_Time + D;
      Schedule (Events, Event'(Time => Now + D, Kind => Departure,
                               Teller => T, Who => null, Next => null));
   end Start_Service;

   function Free_Teller return Natural is
   begin
      for T in Tellers'Range loop
         if Tellers (T).Current = null then
            return T;
         end if;
      end loop;
      return 0;
   end Free_Teller;

   function Errands (Seed : Natural) return null or Errand is
     (if Seed mod 4 = 0 then null
      else Errand'(1 + Seed mod 7, Errands (Seed / 4)));

   Ev : Event;
   Seed : Natural := 7;
begin
   --  arrivals
   for I in 1 .. 25 loop
      Seed := (Seed * 75 + 74) mod 65537;
      declare
         Todo : constant null or Errand :=
           (declare E : constant Opt_Errand := Errands (1 + Seed mod 97);
            begin (if E = null then Errand'(2, null) else E));
      begin
         Schedule (Events, Event'(Time => I * 3 + Seed mod 4, Kind => Arrival,
                                  Teller => 0,
                                  Who => Customer'(I, 0, Todo),
                                  Next => null));
      end;
   end loop;

   while Events /= null loop
      Pop (Events, Ev);
      Now := Ev.Time;
      case Ev.Kind is
         when Arrival =>
            Ev.Who.Arrived := Now;
            declare
               T : constant Natural := Free_Teller;
            begin
               if T /= 0 then
                  Start_Service (T, Ev.Who);
               else
                  Enqueue (Line, Ev.Who);
               end if;
            end;
         when Departure =>
            declare
               T : constant Positive := Ev.Teller;
               Next_C : Customer;
            begin
               Put_Line ("t=" & Now'Image & " teller" & T'Image & " done with"
                         & Tellers (T).Current.Id'Image
                         & " queue" & Line.Length'Image);
               Tellers (T).Served := Tellers (T).Served + 1;
               Tellers (T).Current := null;
               Done := Done + 1;
               if Line.Length > 0 then
                  Dequeue (Line, Next_C);
                  Start_Service (T, Next_C);
               end if;
            end;
      end case;
   end loop;

   for T in Tellers'Range loop
      Put_Line ("teller" & T'Image & " served" & Tellers (T).Served'Image
                & " busy" & Tellers (T).Busy_Time'Image
                & " idle now " & Boolean'Image (Tellers (T).Current = null));
   end loop;
   Put_Line ("done" & Done'Image & " end time" & Now'Image
             & " avg wait x100" & Natural'Image (Total_Wait * 100 / Done)
             & " max wait" & Max_Wait'Image
             & " queue empty " & Boolean'Image (Line.Front = null and Line.Back = null));
end Opt_Corpus2_D26_Event_Sim;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: t= 11 teller 1 done with 1 queue 1
--  OUTPUT: t= 20 teller 1 done with 3 queue 3
--  OUTPUT: t= 25 teller 2 done with 2 queue 3
--  OUTPUT: t= 27 teller 1 done with 4 queue 3
--  OUTPUT: t= 29 teller 1 done with 6 queue 3
--  OUTPUT: t= 31 teller 2 done with 5 queue 2
--  OUTPUT: t= 31 teller 1 done with 7 queue 1
--  OUTPUT: t= 33 teller 2 done with 8 queue 1
--  OUTPUT: t= 35 teller 2 done with 10 queue 1
--  OUTPUT: t= 38 teller 1 done with 9 queue 1
--  OUTPUT: t= 46 teller 1 done with 12 queue 3
--  OUTPUT: t= 48 teller 1 done with 13 queue 2
--  OUTPUT: t= 49 teller 1 done with 14 queue 1
--  OUTPUT: t= 51 teller 2 done with 11 queue 1
--  OUTPUT: t= 53 teller 2 done with 16 queue 0
--  OUTPUT: t= 55 teller 1 done with 15 queue 1
--  OUTPUT: t= 61 teller 2 done with 17 queue 1
--  OUTPUT: t= 67 teller 1 done with 18 queue 2
--  OUTPUT: t= 68 teller 2 done with 19 queue 2
--  OUTPUT: t= 69 teller 1 done with 20 queue 1
--  OUTPUT: t= 74 teller 2 done with 21 queue 2
--  OUTPUT: t= 76 teller 2 done with 23 queue 1
--  OUTPUT: t= 83 teller 1 done with 22 queue 1
--  OUTPUT: t= 85 teller 1 done with 25 queue 0
--  OUTPUT: t= 90 teller 2 done with 24 queue 0
--  OUTPUT: teller 1 served 14 busy 79 idle now TRUE
--  OUTPUT: teller 2 served 11 busy 80 idle now TRUE
--  OUTPUT: done 25 end time 90 avg wait x100 296 max wait 9 queue empty TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: t= 11 teller 1 done with 1 queue 1
--  OUTPUT: t= 20 teller 1 done with 3 queue 3
--  OUTPUT: t= 25 teller 2 done with 2 queue 3
--  OUTPUT: t= 27 teller 1 done with 4 queue 3
--  OUTPUT: t= 29 teller 1 done with 6 queue 3
--  OUTPUT: t= 31 teller 2 done with 5 queue 2
--  OUTPUT: t= 31 teller 1 done with 7 queue 1
--  OUTPUT: t= 33 teller 2 done with 8 queue 1
--  OUTPUT: t= 35 teller 2 done with 10 queue 1
--  OUTPUT: t= 38 teller 1 done with 9 queue 1
--  OUTPUT: t= 46 teller 1 done with 12 queue 3
--  OUTPUT: t= 48 teller 1 done with 13 queue 2
--  OUTPUT: t= 49 teller 1 done with 14 queue 1
--  OUTPUT: t= 51 teller 2 done with 11 queue 1
--  OUTPUT: t= 53 teller 2 done with 16 queue 0
--  OUTPUT: t= 55 teller 1 done with 15 queue 1
--  OUTPUT: t= 61 teller 2 done with 17 queue 1
--  OUTPUT: t= 67 teller 1 done with 18 queue 2
--  OUTPUT: t= 68 teller 2 done with 19 queue 2
--  OUTPUT: t= 69 teller 1 done with 20 queue 1
--  OUTPUT: t= 74 teller 2 done with 21 queue 2
--  OUTPUT: t= 76 teller 2 done with 23 queue 1
--  OUTPUT: t= 83 teller 1 done with 22 queue 1
--  OUTPUT: t= 85 teller 1 done with 25 queue 0
--  OUTPUT: t= 90 teller 2 done with 24 queue 0
--  OUTPUT: teller 1 served 14 busy 79 idle now TRUE
--  OUTPUT: teller 2 served 11 busy 80 idle now TRUE
--  OUTPUT: done 25 end time 90 avg wait x100 296 max wait 9 queue empty TRUE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: t= 11 teller 1 done with 1 queue 1
--  OUTPUT: t= 20 teller 1 done with 3 queue 3
--  OUTPUT: t= 25 teller 2 done with 2 queue 3
--  OUTPUT: t= 27 teller 1 done with 4 queue 3
--  OUTPUT: t= 29 teller 1 done with 6 queue 3
--  OUTPUT: t= 31 teller 2 done with 5 queue 2
--  OUTPUT: t= 31 teller 1 done with 7 queue 1
--  OUTPUT: t= 33 teller 2 done with 8 queue 1
--  OUTPUT: t= 35 teller 2 done with 10 queue 1
--  OUTPUT: t= 38 teller 1 done with 9 queue 1
--  OUTPUT: t= 46 teller 1 done with 12 queue 3
--  OUTPUT: t= 48 teller 1 done with 13 queue 2
--  OUTPUT: t= 49 teller 1 done with 14 queue 1
--  OUTPUT: t= 51 teller 2 done with 11 queue 1
--  OUTPUT: t= 53 teller 2 done with 16 queue 0
--  OUTPUT: t= 55 teller 1 done with 15 queue 1
--  OUTPUT: t= 61 teller 2 done with 17 queue 1
--  OUTPUT: t= 67 teller 1 done with 18 queue 2
--  OUTPUT: t= 68 teller 2 done with 19 queue 2
--  OUTPUT: t= 69 teller 1 done with 20 queue 1
--  OUTPUT: t= 74 teller 2 done with 21 queue 2
--  OUTPUT: t= 76 teller 2 done with 23 queue 1
--  OUTPUT: t= 83 teller 1 done with 22 queue 1
--  OUTPUT: t= 85 teller 1 done with 25 queue 0
--  OUTPUT: t= 90 teller 2 done with 24 queue 0
--  OUTPUT: teller 1 served 14 busy 79 idle now TRUE
--  OUTPUT: teller 2 served 11 busy 80 idle now TRUE
--  OUTPUT: done 25 end time 90 avg wait x100 296 max wait 9 queue empty TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: t= 11 teller 1 done with 1 queue 1
--  OUTPUT: t= 20 teller 1 done with 3 queue 3
--  OUTPUT: t= 25 teller 2 done with 2 queue 3
--  OUTPUT: t= 27 teller 1 done with 4 queue 3
--  OUTPUT: t= 29 teller 1 done with 6 queue 3
--  OUTPUT: t= 31 teller 2 done with 5 queue 2
--  OUTPUT: t= 31 teller 1 done with 7 queue 1
--  OUTPUT: t= 33 teller 2 done with 8 queue 1
--  OUTPUT: t= 35 teller 2 done with 10 queue 1
--  OUTPUT: t= 38 teller 1 done with 9 queue 1
--  OUTPUT: t= 46 teller 1 done with 12 queue 3
--  OUTPUT: t= 48 teller 1 done with 13 queue 2
--  OUTPUT: t= 49 teller 1 done with 14 queue 1
--  OUTPUT: t= 51 teller 2 done with 11 queue 1
--  OUTPUT: t= 53 teller 2 done with 16 queue 0
--  OUTPUT: t= 55 teller 1 done with 15 queue 1
--  OUTPUT: t= 61 teller 2 done with 17 queue 1
--  OUTPUT: t= 67 teller 1 done with 18 queue 2
--  OUTPUT: t= 68 teller 2 done with 19 queue 2
--  OUTPUT: t= 69 teller 1 done with 20 queue 1
--  OUTPUT: t= 74 teller 2 done with 21 queue 2
--  OUTPUT: t= 76 teller 2 done with 23 queue 1
--  OUTPUT: t= 83 teller 1 done with 22 queue 1
--  OUTPUT: t= 85 teller 1 done with 25 queue 0
--  OUTPUT: t= 90 teller 2 done with 24 queue 0
--  OUTPUT: teller 1 served 14 busy 79 idle now TRUE
--  OUTPUT: teller 2 served 11 busy 80 idle now TRUE
--  OUTPUT: done 25 end time 90 avg wait x100 296 max wait 9 queue empty TRUE
