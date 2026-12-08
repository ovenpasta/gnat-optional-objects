--  Test copy of examples/slot_maps_demo.adb (unit renamed; the generic
--  slot map and its handles are copied in support/): built with the
--  interference check on and with -gnatp, at -O0 and -O2, under the memory
--  checker; the same output is expected in every variant.

--  Client of the generic slot map (slot_maps.ads): instances for String
--  (an indefinite element type), a user record, a private type from another
--  unit (Unbounded_String), a record that itself has optional components (a
--  binary tree), and a controlled payload that counts its copies and
--  finalizations (growing the store moves the payloads: no copy; every
--  element is finalized exactly once). On top of it, a generic doubly
--  linked list whose nodes live in an instance of Slot_Maps made inside the
--  generic (links are handles), instantiated for String and Integer.
--
--  Build: gnatmake -gnatX0 slot_maps_demo.adb (also -O2, -gnatp: same
--  output; valgrind-clean).
--
--  Friction met while writing it:
--
--  1. The list nodes hold the item as "Value : null or Item" (Item is an
--     indefinite formal type, which cannot be a component): an optional
--     component is how an indefinite value is stored in a record, without
--     an access type. Reading it ("Get (M, H).Value") yields a copy of the
--     whole node first; "Lists.First_Value" goes through Update instead
--     when the value is large. Nothing missing, but a reference type onto
--     a payload (AI22-0152-1 does not have one) would avoid the copy.
--
--  2. A list of Integer: "null or Item" with Item => Integer is rejected
--     at the instantiation ("instantiation error at ...", "null inclusion
--     is not yet supported for elementary types"), so the Integer list
--     stores a one-component record instead (Int_Box).
--
--  3. The interference check works through the instance: a Process given
--     to Update that removes the element being updated raises
--     Program_Error "optional object is in use" before anything changes
--     (not shown here, since the output must be the same with -gnatp, where
--     that is erroneous: see tests/optional/opt_generic_interference.adb).

pragma Extensions_Allowed (All_Extensions);
with Ada.Text_IO;           use Ada.Text_IO;
with Ada.Exceptions;
with Ada.Finalization;
with Ada.Strings.Unbounded;
with Slot_Handles;
with Slot_Maps;

procedure Opt_Example_Slot_Maps is

   package UB renames Ada.Strings.Unbounded;

   --  A controlled payload that counts the live values and the copies

   package Counted is
      type C is new Ada.Finalization.Controlled with record
         Id : Integer := 0;
      end record;
      overriding procedure Initialize (X : in out C);
      overriding procedure Adjust (X : in out C);
      overriding procedure Finalize (X : in out C);
      Live, Copies : Integer := 0;
   end Counted;

   package body Counted is
      overriding procedure Initialize (X : in out C) is
      begin
         Live := Live + 1;
      end Initialize;

      overriding procedure Adjust (X : in out C) is
      begin
         Live := Live + 1;
         Copies := Copies + 1;
      end Adjust;

      overriding procedure Finalize (X : in out C) is
      begin
         if X.Id >= 0 then
            Live := Live - 1;
            X.Id := -1;
         end if;
      end Finalize;
   end Counted;

   use type Counted.C;

   --  A doubly linked list of items, built on a slot map

   generic
      type Item (<>) is private;
   package Lists is
      type List is limited private;
      procedure Append (L : in out List; V : Item);
      procedure Remove_First (L : in out List);
      generic
         with procedure Process (V : Item);
      procedure Each (L : List; Forward : Boolean);
      function Length (L : List) return Natural;
   private
      type Node is record
         Value      : null or Item;
         Prev, Next : Slot_Handles.Handle := Slot_Handles.No_Handle;
      end record;
      package Maps is new Slot_Maps (Node);
      type List is limited record
         Nodes       : Maps.Map;
         First, Last : Maps.Handle := Maps.No_Handle;
      end record;
   end Lists;

   package body Lists is
      use type Slot_Handles.Handle;

      procedure Set_Next (N : in out Node; H : Maps.Handle) is
      begin
         N.Next := H;
      end Set_Next;

      procedure Set_Prev (N : in out Node; H : Maps.Handle) is
      begin
         N.Prev := H;
      end Set_Prev;

      procedure Append (L : in out List; V : Item) is
         H : constant Maps.Handle :=
           Maps.Insert (L.Nodes, Node'(Value => V, Prev => L.Last,
                                       Next => Maps.No_Handle));
      begin
         if L.Last = Maps.No_Handle then
            L.First := H;
         else
            declare
               Prev : Node := Maps.Get (L.Nodes, L.Last);
            begin
               Set_Next (Prev, H);
               Maps.Replace (L.Nodes, L.Last, Prev);
            end;
         end if;

         L.Last := H;
      end Append;

      procedure Remove_First (L : in out List) is
         Old  : constant Maps.Handle := L.First;
         Next : constant Maps.Handle := Maps.Get (L.Nodes, Old).Next;
      begin
         if Next = Maps.No_Handle then
            L.Last := Maps.No_Handle;
         else
            declare
               N : Node := Maps.Get (L.Nodes, Next);
            begin
               Set_Prev (N, Maps.No_Handle);
               Maps.Replace (L.Nodes, Next, N);
            end;
         end if;

         L.First := Next;
         Maps.Remove (L.Nodes, Old);
      end Remove_First;

      procedure Each (L : List; Forward : Boolean) is
         H : Maps.Handle := (if Forward then L.First else L.Last);
      begin
         while H /= Maps.No_Handle loop
            declare
               N : constant Node := Maps.Get (L.Nodes, H);
            begin
               Process (N.Value);
               H := (if Forward then N.Next else N.Prev);
            end;
         end loop;
      end Each;

      function Length (L : List) return Natural is
        (Maps.Length (L.Nodes));
   end Lists;

   --  Element types

   type Point is record
      X, Y : Integer;
   end record;

   type Tree is record
      Key         : Integer;
      Left, Right : null or Tree;
   end record;

   function Size (T : null or Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   function Leaf (K : Integer) return Tree is
     (Key => K, Left => null, Right => null);

   type Payload is record
      Tag  : Counted.C;
      Name : UB.Unbounded_String;
   end record;

   function Make (I : Integer; S : String) return Payload is
   begin
      return P : Payload do
         P.Tag.Id := I;
         P.Name := UB.To_Unbounded_String (S);
      end return;
   end Make;

   type Int_Box is record
      V : Integer;
   end record;

   --  Instances

   package String_Maps  is new Slot_Maps (String);
   package Point_Maps   is new Slot_Maps (Point);
   package UString_Maps is new Slot_Maps (UB.Unbounded_String);
   package Tree_Maps    is new Slot_Maps (Tree);
   package Payload_Maps is new Slot_Maps (Payload);

   package String_Lists is new Lists (String);
   package Int_Lists    is new Lists (Int_Box);

   procedure Show_String (V : String) is
   begin
      Put (" " & V);
   end Show_String;

   procedure Show_Int (V : Int_Box) is
   begin
      Put (V.V'Image);
   end Show_Int;

   procedure Each_String is new String_Lists.Each (Show_String);
   procedure Each_Int is new Int_Lists.Each (Show_Int);

begin
   --  Strings: insert, remove, reuse of a slot, stale handle

   declare
      use String_Maps;
      M          : Map;
      A, B, C, D : Handle;
   begin
      A := Insert (M, "alpha");
      B := Insert (M, "beta");
      C := Insert (M, "gamma");
      Put_Line ("strings:" & Length (M)'Image & " " & Get (M, B));
      Remove (M, B);
      D := Insert (M, "delta, a longer one");
      Put_Line ("reused " & Image (D) & " for " & Image (B) & ": "
                & Get (M, D));
      Put_Line ("stale " & Image (B) & ": " & Boolean'Image (Valid (M, B)));
      begin
         Put_Line (Get (M, B));
      exception
         when E : Constraint_Error =>
            Put_Line ("get refused: " & Ada.Exceptions.Exception_Message (E));
      end;
      Replace (M, A, "ALPHA!");
      Put_Line (Get (M, A));
      Put_Line ("taken: " & Take (M, C));
      Put_Line ("left:" & Length (M)'Image);
   end;

   --  Points: growth of the store

   declare
      use Point_Maps;
      M : Map;
      H : array (1 .. 20) of Handle;
      S : Integer := 0;
   begin
      for I in H'Range loop
         H (I) := Insert (M, (I, -I));
      end loop;

      for I in H'Range loop
         S := S + Get (M, H (I)).X;
      end loop;

      Put_Line ("points:" & Length (M)'Image & " capacity" & Capacity (M)'Image
                & " sum" & S'Image);
   end;

   --  Unbounded strings (a private type of another unit)

   declare
      use UString_Maps;
      M : Map;
      H : constant Handle := Insert (M, UB.To_Unbounded_String ("u1"));

      procedure Shout (E : in out UB.Unbounded_String) is
      begin
         UB.Append (E, "!!");
      end Shout;

      procedure Shout_All is new Update (Shout);
   begin
      Shout_All (M, H);
      Put_Line ("unbounded: " & UB.To_String (Get (M, H)));
   end;

   --  Trees (an element type with optional components)

   declare
      use Tree_Maps;
      M : Map;
      T : constant Handle :=
        Insert (M, (Key => 1, Left => Leaf (2),
                    Right => Tree'(Key => 3, Left => Leaf (4),
                                   Right => null)));
      U : Handle;
   begin
      for I in 1 .. 9 loop
         U := Insert (M, Leaf (10 + I));
      end loop;

      Put_Line ("trees:" & Size (Get (M, T))'Image & Length (M)'Image
                & Get (M, U).Key'Image);
   end;

   --  Controlled payloads: the copies made when the store grows

   declare
      use Payload_Maps;
      Copies_Before : Integer;
      H             : Handle;
   begin
      declare
         M : Map;
      begin
         for I in 1 .. 4 loop
            H := Insert (M, Make (I, "p" & I'Image));
         end loop;

         Copies_Before := Counted.Copies;
         for I in 5 .. 17 loop       --  grows from 4 to 8 to 16 to 32
            H := Insert (M, Make (I, "p" & I'Image));
         end loop;

         --  One copy per insert (the element into its block), none when
         --  the store grows: the payloads are moved

         Put_Line ("payloads:" & Length (M)'Image & " capacity"
                   & Capacity (M)'Image & " copies for 13 inserts:"
                   & Integer'Image (Counted.Copies - Copies_Before)
                   & " live" & Counted.Live'Image);
      end;

      Put_Line ("after the map: live" & Counted.Live'Image);
   end;

   --  Generic lists built on slot maps

   declare
      L : String_Lists.List;
      K : Int_Lists.List;
   begin
      String_Lists.Append (L, "one");
      String_Lists.Append (L, "two");
      String_Lists.Append (L, "three");
      Put ("list:");
      Each_String (L, True);
      Put (" /");
      Each_String (L, False);
      New_Line;
      String_Lists.Remove_First (L);
      Put ("list:");
      Each_String (L, True);
      Put_Line (" (" & String_Lists.Length (L)'Image & " )");

      for I in 1 .. 6 loop
         Int_Lists.Append (K, (V => I * I));
      end loop;

      Put ("ints:");
      Each_Int (K, False);
      New_Line;
   end;
end Opt_Example_Slot_Maps;

--  TEST: run -gnatX0
--  WITH: support/slot_handles.ads support/slot_maps.ads support/slot_maps.adb
--  VALGRIND
--  OUTPUT: strings: 3 beta
--  OUTPUT: reused < 2/ 1 > for < 2/ 0 >: delta, a longer one
--  OUTPUT: stale < 2/ 0 >: FALSE
--  OUTPUT: get refused: stale handle < 2/ 0 >
--  OUTPUT: ALPHA!
--  OUTPUT: taken: gamma
--  OUTPUT: left: 2
--  OUTPUT: points: 20 capacity 32 sum 210
--  OUTPUT: unbounded: u1!!
--  OUTPUT: trees: 4 10 19
--  OUTPUT: payloads: 17 capacity 32 copies for 13 inserts: 13 live 17
--  OUTPUT: after the map: live 0
--  OUTPUT: list: one two three / three two one
--  OUTPUT: list: two three ( 2 )
--  OUTPUT: ints: 36 25 16 9 4 1
--  TEST: run -gnatX0 -O2
--  WITH: support/slot_handles.ads support/slot_maps.ads support/slot_maps.adb
--  VALGRIND
--  OUTPUT: strings: 3 beta
--  OUTPUT: reused < 2/ 1 > for < 2/ 0 >: delta, a longer one
--  OUTPUT: stale < 2/ 0 >: FALSE
--  OUTPUT: get refused: stale handle < 2/ 0 >
--  OUTPUT: ALPHA!
--  OUTPUT: taken: gamma
--  OUTPUT: left: 2
--  OUTPUT: points: 20 capacity 32 sum 210
--  OUTPUT: unbounded: u1!!
--  OUTPUT: trees: 4 10 19
--  OUTPUT: payloads: 17 capacity 32 copies for 13 inserts: 13 live 17
--  OUTPUT: after the map: live 0
--  OUTPUT: list: one two three / three two one
--  OUTPUT: list: two three ( 2 )
--  OUTPUT: ints: 36 25 16 9 4 1
--  TEST: run -gnatX0 -gnatp
--  WITH: support/slot_handles.ads support/slot_maps.ads support/slot_maps.adb
--  VALGRIND
--  OUTPUT: strings: 3 beta
--  OUTPUT: reused < 2/ 1 > for < 2/ 0 >: delta, a longer one
--  OUTPUT: stale < 2/ 0 >: FALSE
--  OUTPUT: get refused: stale handle < 2/ 0 >
--  OUTPUT: ALPHA!
--  OUTPUT: taken: gamma
--  OUTPUT: left: 2
--  OUTPUT: points: 20 capacity 32 sum 210
--  OUTPUT: unbounded: u1!!
--  OUTPUT: trees: 4 10 19
--  OUTPUT: payloads: 17 capacity 32 copies for 13 inserts: 13 live 17
--  OUTPUT: after the map: live 0
--  OUTPUT: list: one two three / three two one
--  OUTPUT: list: two three ( 2 )
--  OUTPUT: ints: 36 25 16 9 4 1
--  TEST: run -gnatX0 -gnatp -O2
--  WITH: support/slot_handles.ads support/slot_maps.ads support/slot_maps.adb
--  VALGRIND
--  OUTPUT: strings: 3 beta
--  OUTPUT: reused < 2/ 1 > for < 2/ 0 >: delta, a longer one
--  OUTPUT: stale < 2/ 0 >: FALSE
--  OUTPUT: get refused: stale handle < 2/ 0 >
--  OUTPUT: ALPHA!
--  OUTPUT: taken: gamma
--  OUTPUT: left: 2
--  OUTPUT: points: 20 capacity 32 sum 210
--  OUTPUT: unbounded: u1!!
--  OUTPUT: trees: 4 10 19
--  OUTPUT: payloads: 17 capacity 32 copies for 13 inserts: 13 live 17
--  OUTPUT: after the map: live 0
--  OUTPUT: list: one two three / three two one
--  OUTPUT: list: two three ( 2 )
--  OUTPUT: ints: 36 25 16 9 4 1
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/slot_handles.ads support/slot_maps.ads support/slot_maps.adb
--  EXPECT-LINE: rejected: 0
