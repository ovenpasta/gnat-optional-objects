--  Test copy of examples/slot_map.adb (unit renamed): built with the
--  interference check on and with -gnatp, at -O0 and -O2, under the memory
--  checker; the same output is expected in every variant.

--  A slot map: reusable slots with a generation counter (AI22-0152-1: "a
--  cursor can be a combination of an index and a 'generation' number").
--  A handle is (Index, Generation); a slot stores its generation and an
--  optional payload; Insert reuses free slots through a free list threaded
--  through the slots; Remove nulls the payload and bumps the generation,
--  so a stale handle is detected even after its slot has been reused. On
--  top of it, a doubly linked ring whose Prev/Next links are handles:
--  insertion at the back, removal in the middle, traversal both ways.
--
--  Build: gnatmake -gnatX0 slot_map.adb (also -O2, -gnatp: same output;
--  valgrind-clean).
--
--  Friction met while writing it (compiler at 3c180e53c):
--
--  1. "if First = H then" with First : null or Handle and H : Handle
--     -> error: invalid operand types for operator "="
--        (left operand has type null or "Handle", right operand has type
--        "Handle"); assignment and parameter passing between the two
--        work, equality does not.
--     Rewrite: "Handle'(First) = H" (after a test First /= null).
--     Resolved in step 3.4: "First = H" is False when First is null,
--     otherwise the equality of the handles (Unlink uses it).
--
--  2. A conditional expression mixing an optional and a call into the
--     container: "H := (if Forward then First
--                       else M.Slots (First.Index).Payload.Prev);"
--     -> error: optional object used in a construct where interference
--        cannot be checked (not yet supported)
--     (no suggested fix was printed). Rewrite: a function Step with an
--     if statement and two return statements.
--     Resolved in step 3.4: the verifier accepts it (the pointer captured
--     for the conversion of First is pinned before any other code runs);
--     Walk now uses the conditional expression. A rejection always prints
--     a possible fix.
--
--  3. A vector of optionals, "Ada.Containers.Vectors (Slot_Index,
--     null or Element)" -> error: subtype name cannot be used as operand
--     (instantiation abandoned). Rewrite: the payload is an optional
--     component of a record Slot, and the vector holds Slots: this works,
--     including updates through the implicit Reference
--     ("M.Slots (I).Payload.Next := H").
--
--  4. An Ada 2012 reference type to the payload of a slot,
--     "type Ref (E : not null access Element) is null record
--        with Implicit_Dereference => E;" returning
--     "S (I).Payload'Access" (Payload declared aliased)
--     -> error: expected an access type with designated type "Element" /
--        found an access type with designated type null or "Element"
--     Rewrite: no accessor; the code names M.Slots (H.Index).Payload.
--     (An Update procedure taking an access-to-procedure works, and a
--     callback that removes the element being updated raises
--     Program_Error "optional object is in use", as it should.)
--
--  5. Not specific to optionals: passing
--     "M.Slots (First.Index).Payload.Prev" directly as an actual to a
--     procedure that inserts (appends to the vector) raises Program_Error
--     "attempt to tamper with cursors" from Ada.Containers (the actual
--     holds a Reference across the call). Rewrite: copy it to a constant.
--
--  Cost note: Prev/Next are "null or Handle" (no sentinel needed), but an
--  optional of a small record is a heap block until the inline
--  representation exists: every link update allocates.

pragma Extensions_Allowed (All_Extensions);
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Vectors;
with Ada.Exceptions;

procedure Opt_Example_Slot_Map is

   subtype Slot_Index is Positive;

   type Handle is record
      Index      : Slot_Index;
      Generation : Natural;
   end record;

   function Image (H : Handle) return String is
     ("<" & H.Index'Image & "/" & H.Generation'Image & " >");

   --  Payload: a ring element with links to its neighbours by handle.
   type Element (Len : Natural) is record
      Name       : String (1 .. Len);
      Prev, Next : null or Handle;
   end record;

   type Slot is record
      Generation : Natural := 0;
      Payload    : null or Element;
      Next_Free  : Natural := 0;
   end record;

   package Slot_Vectors is new Ada.Containers.Vectors (Slot_Index, Slot);

   type Map is record
      Slots     : Slot_Vectors.Vector;
      Free_Head : Natural := 0;
      Count     : Natural := 0;
   end record;

   function Valid (M : Map; H : Handle) return Boolean is
     (H.Index <= M.Slots.Last_Index
      and then M.Slots (H.Index).Generation = H.Generation
      and then M.Slots (H.Index).Payload /= null);

   function Insert (M : in out Map; Name : String) return Handle is
      E : null or Element :=
        Element'(Len => Name'Length, Name => Name, Prev => null, Next => null);
      I : Slot_Index;
   begin
      if M.Free_Head /= 0 then
         I := M.Free_Head;
         M.Free_Head := M.Slots (I).Next_Free;
         M.Slots (I).Next_Free := 0;
         M.Slots (I).Payload := E'Move;
      else
         M.Slots.Append (Slot'(Generation => 0, Payload => E'Move,
                               Next_Free => 0));
         I := M.Slots.Last_Index;
      end if;
      M.Count := M.Count + 1;
      return (I, M.Slots (I).Generation);
   end Insert;

   procedure Remove (M : in out Map; H : Handle) is
   begin
      if not Valid (M, H) then
         raise Constraint_Error with "stale handle " & Image (H);
      end if;
      M.Slots (H.Index).Payload := null;
      M.Slots (H.Index).Generation := M.Slots (H.Index).Generation + 1;
      M.Slots (H.Index).Next_Free := M.Free_Head;
      M.Free_Head := H.Index;
      M.Count := M.Count - 1;
   end Remove;

   ---------------------------------------------
   -- A doubly linked ring on top of the map  --
   ---------------------------------------------

   M     : Map;
   First : null or Handle;

   procedure Link_After (Pos : Handle; Name : String; H : out Handle) is
   begin
      H := Insert (M, Name);
      M.Slots (H.Index).Payload.Prev := Pos;
      M.Slots (H.Index).Payload.Next := M.Slots (Pos.Index).Payload.Next;
      M.Slots (M.Slots (Pos.Index).Payload.Next.Index).Payload.Prev := H;
      M.Slots (Pos.Index).Payload.Next := H;
   end Link_After;

   function Push_Back (Name : String) return Handle is
      H : Handle;
   begin
      if First = null then
         H := Insert (M, Name);
         M.Slots (H.Index).Payload.Prev := H;
         M.Slots (H.Index).Payload.Next := H;
         First := H;
      else
         declare
            --  Copied out first: passing the component itself would hold
            --  a Reference into M.Slots across the Append in Insert
            --  (Program_Error "attempt to tamper with cursors").
            Last : constant Handle := M.Slots (First.Index).Payload.Prev;
         begin
            Link_After (Last, Name, H);
         end;
      end if;
      return H;
   end Push_Back;

   procedure Unlink (H : Handle) is
      P : constant Handle := M.Slots (H.Index).Payload.Prev;
      N : constant Handle := M.Slots (H.Index).Payload.Next;
   begin
      if P = H then
         First := null;
      else
         M.Slots (P.Index).Payload.Next := N;
         M.Slots (N.Index).Payload.Prev := P;
         if First = H then
            First := N;
         end if;
      end if;
      Remove (M, H);
   end Unlink;

   function Step (H : Handle; Forward : Boolean) return Handle is
   begin
      if Forward then
         return M.Slots (H.Index).Payload.Next;
      else
         return M.Slots (H.Index).Payload.Prev;
      end if;
   end Step;

   procedure Walk (Forward : Boolean) is
      Start, H : Handle;
   begin
      Put (if Forward then "forward: " else "backward:");
      if First = null then
         Put (" (empty)");
      else
         Start := (if Forward then First
                   else M.Slots (First.Index).Payload.Prev);
         H := Start;
         loop
            Put (" " & M.Slots (H.Index).Payload.Name);
            H := Step (H, Forward);
            exit when H = Start;
         end loop;
      end if;
      New_Line;
   end Walk;

   procedure Lookup (H : Handle) is
   begin
      Put ("lookup " & Image (H) & ": ");
      if Valid (M, H) then
         Put_Line (M.Slots (H.Index).Payload.Name);
      else
         Put_Line ("stale");
      end if;
   end Lookup;

   Mon, Tue, Wed, Thu, Fri, Sat : Handle;
begin
   Mon := Push_Back ("mon");
   Tue := Push_Back ("tue");
   Wed := Push_Back ("wed");
   Thu := Push_Back ("thu");
   Fri := Push_Back ("fri");
   Walk (True);
   Walk (False);
   Unlink (Wed);
   Put_Line ("removed wed, count" & M.Count'Image);
   Walk (True);
   Walk (False);
   Lookup (Wed);
   Sat := Push_Back ("sat");
   Put_Line ("sat reuses slot" & Sat.Index'Image & " of wed:"
             & Boolean'Image (Sat.Index = Wed.Index));
   Lookup (Wed);
   Lookup (Sat);
   Unlink (Mon);
   Walk (True);
   Walk (False);
   Lookup (Mon);
   Lookup (Tue);
   begin
      Remove (M, Wed);
   exception
      when E : Constraint_Error =>
         Put_Line ("remove refused: " & Ada.Exceptions.Exception_Message (E));
   end;
   Unlink (Thu);
   Unlink (Fri);
   Unlink (Tue);
   Unlink (Sat);
   Walk (True);
   Put_Line ("count" & M.Count'Image & " slots" & M.Slots.Last_Index'Image);
end Opt_Example_Slot_Map;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: forward:  mon tue wed thu fri
--  OUTPUT: backward: fri thu wed tue mon
--  OUTPUT: removed wed, count 4
--  OUTPUT: forward:  mon tue thu fri
--  OUTPUT: backward: fri thu tue mon
--  OUTPUT: lookup < 3/ 0 >: stale
--  OUTPUT: sat reuses slot 3 of wed:TRUE
--  OUTPUT: lookup < 3/ 0 >: stale
--  OUTPUT: lookup < 3/ 1 >: sat
--  OUTPUT: forward:  tue thu fri sat
--  OUTPUT: backward: sat fri thu tue
--  OUTPUT: lookup < 1/ 0 >: stale
--  OUTPUT: lookup < 2/ 0 >: tue
--  OUTPUT: remove refused: stale handle < 3/ 0 >
--  OUTPUT: forward:  (empty)
--  OUTPUT: count 0 slots 5

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: forward:  mon tue wed thu fri
--  OUTPUT: backward: fri thu wed tue mon
--  OUTPUT: removed wed, count 4
--  OUTPUT: forward:  mon tue thu fri
--  OUTPUT: backward: fri thu tue mon
--  OUTPUT: lookup < 3/ 0 >: stale
--  OUTPUT: sat reuses slot 3 of wed:TRUE
--  OUTPUT: lookup < 3/ 0 >: stale
--  OUTPUT: lookup < 3/ 1 >: sat
--  OUTPUT: forward:  tue thu fri sat
--  OUTPUT: backward: sat fri thu tue
--  OUTPUT: lookup < 1/ 0 >: stale
--  OUTPUT: lookup < 2/ 0 >: tue
--  OUTPUT: remove refused: stale handle < 3/ 0 >
--  OUTPUT: forward:  (empty)
--  OUTPUT: count 0 slots 5

--  TEST: run -gnatX0 -gnatp
--  VALGRIND
--  OUTPUT: forward:  mon tue wed thu fri
--  OUTPUT: backward: fri thu wed tue mon
--  OUTPUT: removed wed, count 4
--  OUTPUT: forward:  mon tue thu fri
--  OUTPUT: backward: fri thu tue mon
--  OUTPUT: lookup < 3/ 0 >: stale
--  OUTPUT: sat reuses slot 3 of wed:TRUE
--  OUTPUT: lookup < 3/ 0 >: stale
--  OUTPUT: lookup < 3/ 1 >: sat
--  OUTPUT: forward:  tue thu fri sat
--  OUTPUT: backward: sat fri thu tue
--  OUTPUT: lookup < 1/ 0 >: stale
--  OUTPUT: lookup < 2/ 0 >: tue
--  OUTPUT: remove refused: stale handle < 3/ 0 >
--  OUTPUT: forward:  (empty)
--  OUTPUT: count 0 slots 5

--  TEST: run -gnatX0 -gnatp -O2
--  VALGRIND
--  OUTPUT: forward:  mon tue wed thu fri
--  OUTPUT: backward: fri thu wed tue mon
--  OUTPUT: removed wed, count 4
--  OUTPUT: forward:  mon tue thu fri
--  OUTPUT: backward: fri thu tue mon
--  OUTPUT: lookup < 3/ 0 >: stale
--  OUTPUT: sat reuses slot 3 of wed:TRUE
--  OUTPUT: lookup < 3/ 0 >: stale
--  OUTPUT: lookup < 3/ 1 >: sat
--  OUTPUT: forward:  tue thu fri sat
--  OUTPUT: backward: sat fri thu tue
--  OUTPUT: lookup < 1/ 0 >: stale
--  OUTPUT: lookup < 2/ 0 >: tue
--  OUTPUT: remove refused: stale handle < 3/ 0 >
--  OUTPUT: forward:  (empty)
--  OUTPUT: count 0 slots 5
