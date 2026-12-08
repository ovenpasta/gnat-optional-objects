--  Review 8 corpus program (tools/review8/c/src/e19_calendar.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Calendar of events stored in an augmented interval tree (BST keyed by
--  start time, each node caching the maximum end time of its subtree).
--  Booking with conflict detection, all-overlaps query, free-slot
--  search, cancellation, rescheduling (remove + reinsert), attendee
--  lists as optional linked lists inside each event.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E19_Calendar is

   subtype Minute is Natural range 0 .. 24 * 60;

   type Person is record
      Initial : Character;
      Next    : null or Person;
   end record;

   type Event is record
      Id         : Positive;
      Start, Stop : Minute;          --  [Start, Stop)
      Room       : Character;
      Attendees  : null or Person;
   end record;

   type Node is record
      Ev       : Event;
      Max_Stop : Minute;
      Left     : null or Node;
      Right    : null or Node;
   end record;

   subtype Tree is null or Node;

   function Img (M : Minute) return String is
      H : constant Natural := M / 60;
      N : constant Natural := M mod 60;
      function Two (X : Natural) return String is
        (Character'Val (48 + X / 10) & Character'Val (48 + X mod 10));
   begin
      return Two (H) & ":" & Two (N);
   end Img;

   function Max_Of (T : Tree) return Minute is (if T = null then 0 else T.Max_Stop);

   procedure Fix (T : in out Node) is
   begin
      T.Max_Stop := Minute'Max (T.Ev.Stop, Minute'Max (Max_Of (T.Left), Max_Of (T.Right)));
   end Fix;

   procedure Insert (T : in out Tree; E : Event) is
   begin
      if T = null then
         T := Node'(Ev => E, Max_Stop => E.Stop, Left => null, Right => null);
      else
         if E.Start < T.Ev.Start
           or else (E.Start = T.Ev.Start and then E.Id < T.Ev.Id)
         then
            Insert (T.Left, E);
         else
            Insert (T.Right, E);
         end if;
         Fix (T);
      end if;
   end Insert;

   function Overlaps (E : Event; S, F : Minute) return Boolean is
     (E.Start < F and then S < E.Stop);

   function Any_Overlap (T : Tree; S, F : Minute; Room : Character) return Boolean is
   begin
      if T = null or else T.Max_Stop <= S then
         return False;
      end if;
      if T.Ev.Room = Room and then Overlaps (T.Ev, S, F) then
         return True;
      end if;
      if Any_Overlap (T.Left, S, F, Room) then
         return True;
      end if;
      return T.Ev.Start < F and then Any_Overlap (T.Right, S, F, Room);
   end Any_Overlap;

   procedure Report_Overlaps (T : Tree; S, F : Minute) is
   begin
      if T = null or else T.Max_Stop <= S then
         return;
      end if;
      Report_Overlaps (T.Left, S, F);
      if Overlaps (T.Ev, S, F) then
         Put ("  #" & T.Ev.Id'Image & " " & Img (T.Ev.Start) & "-" & Img (T.Ev.Stop)
              & " room " & T.Ev.Room);
         New_Line;
      end if;
      if T.Ev.Start < F then
         Report_Overlaps (T.Right, S, F);
      end if;
   end Report_Overlaps;

   function Min_Node (T : Tree) return Event is
     (if T.Left = null then T.Ev else Min_Node (T.Left));

   procedure Remove (T : in out Tree; Id : Positive; Start : Minute; Gone : out Tree) is
   begin
      if T = null then
         Gone := null;
         return;
      end if;
      if T.Ev.Id = Id then
         Gone := T;
         Gone.Left := null;
         Gone.Right := null;
         if T.Left = null then
            T := T.Right;
         elsif T.Right = null then
            T := T.Left;
         else
            declare
               M : constant Event := Min_Node (T.Right);
               Dummy : Tree;
            begin
               Remove (T.Right, M.Id, M.Start, Dummy);
               T.Ev := M;
               Fix (T);
            end;
         end if;
      elsif Start < T.Ev.Start or else (Start = T.Ev.Start and then Id < T.Ev.Id) then
         Remove (T.Left, Id, Start, Gone);
         Fix (T);
      else
         Remove (T.Right, Id, Start, Gone);
         Fix (T);
      end if;
   end Remove;

   Cal     : Tree;
   Next_Id : Positive := 1;

   function Book (S, F : Minute; Room : Character; Who : String) return Natural is
      E : Event := (Id => Next_Id, Start => S, Stop => F, Room => Room, Attendees => null);
   begin
      if Any_Overlap (Cal, S, F, Room) then
         Put_Line ("conflict: room " & Room & " " & Img (S) & "-" & Img (F));
         return 0;
      end if;
      for C of reverse Who loop
         E.Attendees := Person'(Initial => C, Next => E.Attendees);
      end loop;
      Insert (Cal, E);
      Next_Id := Next_Id + 1;
      return E.Id;
   end Book;

   procedure Add_Attendee (T : in out Tree; Id : Positive; C : Character) is
   begin
      if T = null then
         return;
      elsif T.Ev.Id = Id then
         declare
            procedure Append (L : in out null or Person) is
            begin
               if L = null then
                  L := Person'(C, null);
               elsif L.Initial /= C then
                  Append (L.Next);
               end if;
            end Append;
         begin
            Append (T.Ev.Attendees);
         end;
      else
         Add_Attendee (T.Left, Id, C);
         Add_Attendee (T.Right, Id, C);
      end if;
   end Add_Attendee;

   function Who (L : null or Person) return String is
     (if L = null then "" else L.Initial & Who (L.Next));

   procedure Agenda (T : Tree) is
   begin
      if T /= null then
         Agenda (T.Left);
         Put_Line ("  " & Img (T.Ev.Start) & "-" & Img (T.Ev.Stop) & " #" & T.Ev.Id'Image
                   & " room " & T.Ev.Room & " [" & Who (T.Ev.Attendees) & "]");
         Agenda (T.Right);
      end if;
   end Agenda;

   function First_Free (Room : Character; From, Len : Minute) return Minute is
      S : Minute := From;
   begin
      while S + Len <= Minute'Last loop
         if not Any_Overlap (Cal, S, S + Len, Room) then
            return S;
         end if;
         S := S + 15;
      end loop;
      return Minute'Last;
   end First_Free;

   procedure Reschedule (Id : Positive; Start : Minute; New_Start : Minute) is
      Gone : Tree;
   begin
      Remove (Cal, Id, Start, Gone);
      if Gone = null then
         Put_Line ("reschedule: no event" & Id'Image);
         return;
      end if;
      declare
         E   : Event := Gone.Ev;
         Len : constant Minute := E.Stop - E.Start;
      begin
         E.Start := New_Start;
         E.Stop := New_Start + Len;
         if Any_Overlap (Cal, E.Start, E.Stop, E.Room) then
            Put_Line ("reschedule of" & Id'Image & " conflicts, kept");
            Insert (Cal, Gone.Ev);
         else
            Insert (Cal, E);
         end if;
      end;
   end Reschedule;

   function Count (T : Tree) return Natural is
     (if T = null then 0 else 1 + Count (T.Left) + Count (T.Right));

   function Valid (T : Tree) return Boolean is
     (T = null
      or else (T.Max_Stop = Minute'Max (T.Ev.Stop, Minute'Max (Max_Of (T.Left), Max_Of (T.Right)))
               and then Valid (T.Left) and then Valid (T.Right)));

   Ids : array (1 .. 12) of Natural := (others => 0);
   Gone : Tree;
begin
   Ids (1) := Book (9 * 60, 10 * 60, 'A', "abc");
   Ids (2) := Book (9 * 60 + 30, 11 * 60, 'B', "de");
   Ids (3) := Book (9 * 60 + 45, 10 * 60 + 15, 'A', "x");
   Ids (4) := Book (13 * 60, 14 * 60 + 30, 'A', "fgh");
   Ids (5) := Book (8 * 60, 9 * 60, 'A', "a");
   Ids (6) := Book (10 * 60, 12 * 60, 'C', "bdf");
   Ids (7) := Book (11 * 60, 11 * 60 + 30, 'B', "e");
   Ids (8) := Book (16 * 60, 17 * 60, 'B', "ghij");
   Ids (9) := Book (12 * 60, 13 * 60, 'A', "");
   Put_Line ("events" & Count (Cal)'Image & " valid " & Valid (Cal)'Image);
   Agenda (Cal);

   Add_Attendee (Cal, 8, 'z');
   Add_Attendee (Cal, 8, 'y');
   Add_Attendee (Cal, 1, 'c');
   Add_Attendee (Cal, 2, 'k');

   Put_Line ("overlapping 10:30-12:30:");
   Report_Overlaps (Cal, 10 * 60 + 30, 12 * 60 + 30);

   Put_Line ("first free A 60min from 08:00: " & Img (First_Free ('A', 8 * 60, 60)));
   Put_Line ("first free B 90min from 09:00: " & Img (First_Free ('B', 9 * 60, 90)));

   Reschedule (3, 13 * 60, 15 * 60);
   Reschedule (4, 8 * 60, 9 * 60 + 30);
   Reschedule (8, 12 * 60, 18 * 60);
   Reschedule (42, 0, 0);
   Remove (Cal, 2, 9 * 60 + 30, Gone);
   Put_Line ("cancelled #" & (if Gone = null then " none" else Gone.Ev.Id'Image)
             & " with [" & (if Gone = null then "" else Who (Gone.Ev.Attendees)) & "]");
   Put_Line ("events" & Count (Cal)'Image & " valid " & Valid (Cal)'Image);
   Agenda (Cal);

   for I in Ids'Range loop
      if Ids (I) /= 0 and then I mod 3 = 0 then
         declare
            E : constant Event := (Id => Ids (I), Start => 0, Stop => 0, Room => '?', Attendees => null);
            Copy : Tree;
         begin
            Copy := Cal;
            Remove (Copy, E.Id, 9 * 60 + 45, Gone);
            Put_Line ("trial removal of" & E.Id'Image & ": copy" & Count (Copy)'Image
                      & " original" & Count (Cal)'Image);
         end;
      end if;
   end loop;
end Opt_Corpus3_E19_Calendar;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: conflict: room A 09:45-10:15
--  OUTPUT: events 8 valid TRUE
--  OUTPUT:   08:00-09:00 # 4 room A [a]
--  OUTPUT:   09:00-10:00 # 1 room A [abc]
--  OUTPUT:   09:30-11:00 # 2 room B [de]
--  OUTPUT:   10:00-12:00 # 5 room C [bdf]
--  OUTPUT:   11:00-11:30 # 6 room B [e]
--  OUTPUT:   12:00-13:00 # 8 room A []
--  OUTPUT:   13:00-14:30 # 3 room A [fgh]
--  OUTPUT:   16:00-17:00 # 7 room B [ghij]
--  OUTPUT: overlapping 10:30-12:30:
--  OUTPUT:   # 2 09:30-11:00 room B
--  OUTPUT:   # 5 10:00-12:00 room C
--  OUTPUT:   # 6 11:00-11:30 room B
--  OUTPUT:   # 8 12:00-13:00 room A
--  OUTPUT: first free A 60min from 08:00: 10:00
--  OUTPUT: first free B 90min from 09:00: 11:30
--  OUTPUT: reschedule of 4 conflicts, kept
--  OUTPUT: reschedule: no event 42
--  OUTPUT: cancelled # 2 with [dek]
--  OUTPUT: events 7 valid TRUE
--  OUTPUT:   08:00-09:00 # 4 room A [a]
--  OUTPUT:   09:00-10:00 # 1 room A [abc]
--  OUTPUT:   10:00-12:00 # 5 room C [bdf]
--  OUTPUT:   11:00-11:30 # 6 room B [e]
--  OUTPUT:   15:00-16:30 # 3 room A [fgh]
--  OUTPUT:   16:00-17:00 # 7 room B [ghij]
--  OUTPUT:   18:00-19:00 # 8 room A [zy]
--  OUTPUT: trial removal of 5: copy 6 original 7
--  OUTPUT: trial removal of 8: copy 7 original 7

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: conflict: room A 09:45-10:15
--  OUTPUT: events 8 valid TRUE
--  OUTPUT:   08:00-09:00 # 4 room A [a]
--  OUTPUT:   09:00-10:00 # 1 room A [abc]
--  OUTPUT:   09:30-11:00 # 2 room B [de]
--  OUTPUT:   10:00-12:00 # 5 room C [bdf]
--  OUTPUT:   11:00-11:30 # 6 room B [e]
--  OUTPUT:   12:00-13:00 # 8 room A []
--  OUTPUT:   13:00-14:30 # 3 room A [fgh]
--  OUTPUT:   16:00-17:00 # 7 room B [ghij]
--  OUTPUT: overlapping 10:30-12:30:
--  OUTPUT:   # 2 09:30-11:00 room B
--  OUTPUT:   # 5 10:00-12:00 room C
--  OUTPUT:   # 6 11:00-11:30 room B
--  OUTPUT:   # 8 12:00-13:00 room A
--  OUTPUT: first free A 60min from 08:00: 10:00
--  OUTPUT: first free B 90min from 09:00: 11:30
--  OUTPUT: reschedule of 4 conflicts, kept
--  OUTPUT: reschedule: no event 42
--  OUTPUT: cancelled # 2 with [dek]
--  OUTPUT: events 7 valid TRUE
--  OUTPUT:   08:00-09:00 # 4 room A [a]
--  OUTPUT:   09:00-10:00 # 1 room A [abc]
--  OUTPUT:   10:00-12:00 # 5 room C [bdf]
--  OUTPUT:   11:00-11:30 # 6 room B [e]
--  OUTPUT:   15:00-16:30 # 3 room A [fgh]
--  OUTPUT:   16:00-17:00 # 7 room B [ghij]
--  OUTPUT:   18:00-19:00 # 8 room A [zy]
--  OUTPUT: trial removal of 5: copy 6 original 7
--  OUTPUT: trial removal of 8: copy 7 original 7
