--  Step 3.4, rough edges: a conditional expression whose dependent
--  expressions are the value of an optional object and a value read
--  through a container (examples/slot_map.adb): accepted by the verifier
--  (the pointer captured for the conversion of the optional object is
--  pinned before any other code runs), and protected: a call in the other
--  branch that releases the optional object while a reference into it is
--  live raises Program_Error.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Vectors;

procedure Opt_Cond_Mixed is
   type Handle is record
      Index : Positive;
      Gen   : Natural;
   end record;

   type Element is record
      Prev, Next : null or Handle;
   end record;

   type Slot is record
      Payload : null or Element;
   end record;

   package Slot_Vectors is new Ada.Containers.Vectors (Positive, Slot);

   type Map is record
      Slots : Slot_Vectors.Vector;
   end record;

   M     : Map;
   First : null or Handle;

   function Step (Forward : Boolean) return Handle is
     (if Forward then First else M.Slots (First.Index).Payload.Prev);

   type Big is record
      Index : Integer;
      Pad   : String (1 .. 32);
   end record;

   Owner : null or Big;

   function Steal (X : aliased Big) return Big is
   begin
      Owner := null;
      return X;
   end Steal;

   H : Handle;
begin
   M.Slots.Append (Slot'(Payload => Element'(Prev => Handle'(2, 0),
                                             Next => Handle'(2, 0))));
   M.Slots.Append (Slot'(Payload => Element'(Prev => Handle'(1, 0),
                                             Next => Handle'(1, 0))));
   First := Handle'(1, 0);

   for Forward in Boolean loop
      H := (if Forward then First else M.Slots (First.Index).Payload.Prev);
      Put_Line (Forward'Image & H.Index'Image & Step (Forward).Index'Image);
   end loop;

   Owner := Big'(7, (others => 'x'));
   for C in Boolean loop
      begin
         declare
            B : constant Big := (if C then Owner else Steal (Owner));
         begin
            Put_Line ("copied" & B.Index'Image);
         end;
      exception
         when Program_Error =>
            Put_Line ("Program_Error " & Boolean'Image (Owner = null));
      end;
   end loop;
end Opt_Cond_Mixed;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: FALSE 2 2
--  OUTPUT: TRUE 1 1
--  OUTPUT: Program_Error FALSE
--  OUTPUT: copied 7

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: FALSE 2 2
--  OUTPUT: TRUE 1 1
--  OUTPUT: Program_Error FALSE
--  OUTPUT: copied 7

--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT-LINE: rejected: 0
