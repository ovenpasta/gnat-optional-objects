--  A generic slot map (AI22-0152-1: "an indexed set of tree nodes, where
--  the nodes are optional elements of a vector", "a cursor can be a
--  combination of an index and a 'generation' number"), written once for
--  any nonlimited element type, definite or not: the payloads are "null or
--  Element", the store is an optional array of slots that grows by moving
--  the payloads into a bigger array (no copy of an element), a free list is
--  threaded through the unused slots, and a handle is (index, generation),
--  so that a stale handle is detected even after its slot has been reused.
--  No access types, no unchecked features, no Ada.Containers.
--
--  Build: see slot_maps_demo.adb.
--
--  Friction met while writing it (compiler at the commit that introduced
--  null inclusions in generic units):
--
--  0. The handle type is not declared in the generic package but in
--     Slot_Handles (see slot_handles.ads): a list whose nodes are elements
--     of a slot map links them by handles of that map, and the node type
--     could not name the handle type of an instance made for it. Not
--     specific to optionals (any generic container whose cursors are
--     stored in its elements has this problem).
--
--  1. "function Get (M : Map; H : Handle) return null or Element" in the
--     spec of a generic subprogram (not of a generic package)
--     -> error: null inclusion is not yet supported in the profile of a
--        generic subprogram
--     Not needed here: the subprograms of a generic package can have
--     optional parameters and results; only the profile of a generic
--     subprogram itself cannot (its wrappers would have to be declared in
--     its generic formal part).
--
--  2. Update takes the element by reference through a generic formal
--     procedure rather than an access-to-subprogram parameter (no access
--     types wanted). A Process that removes or replaces the element it is
--     given raises Program_Error "optional object is in use" (the payload
--     is pinned during the call), as for the non-generic slot_map.adb.
--
--  3. "Store (I).Payload'Move" in Grow: the move is a pointer transfer, so
--     growing the store copies no element; but "null or Slot_Array" (the
--     store) is itself a heap block, and its aggregate "(1 .. N => <>)"
--     builds N null payloads. Fine for a store; a growable array with
--     spare capacity would need the AI22-0148-2 aspects (not done).
--
--  4. An element type with an elementary full view (a scalar actual such
--     as Integer) is rejected at the instantiation:
--       "instantiation error at slot_maps.ads:..."
--       "null inclusion is not yet supported for elementary types"
--     (scalars are a later phase). A private type from another unit is
--     accepted (Unbounded_String in the demo).
--
--  5. "=" on "null or T" for a type T declared in an instance (a list
--     cell of a generic package, used by the client): like the "=" of T
--     itself, it is not directly visible outside the instance, and the
--     wrapper has no name for a "use type". Workaround: the generic
--     declares "subtype Opt_Cell is null or Cell;" and the client writes
--     "use type Inst.Opt_Cell;" (found by the fuzzer template genopt).
--
--  6. Not used here, found while testing: with "null or Node" as the
--     element type of Ada.Containers.Vectors, "V (I).Next" (generalized
--     indexing, overloaded between Constant_Reference and Reference) is
--     rejected ("undefined selector for overloaded prefix");
--     "V.Element (I).Next" and "V.Reference (I).Element.Next" work.

with Slot_Handles;

generic
   type Element (<>) is private;
package Slot_Maps is

   subtype Handle is Slot_Handles.Handle;
   No_Handle : Handle renames Slot_Handles.No_Handle;

   type Map is limited private;

   function Insert (M : in out Map; E : Element) return Handle;
   --  Store E in a free slot (growing the store if needed) and return its
   --  handle

   procedure Remove (M : in out Map; H : Handle);
   --  Release the element of H; Constraint_Error if H is stale

   function Valid (M : Map; H : Handle) return Boolean;

   function Get (M : Map; H : Handle) return Element;
   --  Constraint_Error if H is stale

   procedure Replace (M : in out Map; H : Handle; E : Element);

   function Take (M : in out Map; H : Handle) return Element;
   --  Remove and return the element of H

   function Length (M : Map) return Natural;
   function Capacity (M : Map) return Natural;

   function Image (H : Handle) return String renames Slot_Handles.Image;

   generic
      with procedure Process (E : in out Element);
   procedure Update (M : in out Map; H : Handle);
   --  Call Process on the element of H, in place

   generic
      with procedure Process (H : Handle; E : Element);
   procedure Iterate (M : Map);
   --  Call Process for each element, in slot order

private

   type Slot is record
      Generation : Natural := 0;
      Payload    : null or Element;
      Next_Free  : Natural := 0;
   end record;

   type Slot_Array is array (Positive range <>) of Slot;

   type Map is limited record
      Store     : null or Slot_Array;
      Last      : Natural := 0;  --  slots used so far (high-water mark)
      Free_Head : Natural := 0;  --  first slot of the free list, 0 if none
      Live      : Natural := 0;  --  elements stored
   end record;

end Slot_Maps;
