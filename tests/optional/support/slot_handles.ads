--  The handles of the generic slot maps (slot_maps.ads): an index and a
--  generation. The type is declared outside of the generic package so that
--  an element type can contain handles of its own map (the links of the
--  nodes of a list, see slot_maps_demo.adb): an instance cannot be made
--  before its element type is complete, and the element type could not
--  name the handle type of the instance. Handles of different maps
--  therefore have the same type; a map checks the index and the generation
--  of the handles it is given.

package Slot_Handles is

   type Handle is record
      Index      : Natural := 0;
      Generation : Natural := 0;
   end record;

   No_Handle : constant Handle := (0, 0);

   function Image (H : Handle) return String is
     ("<" & H.Index'Image & "/" & H.Generation'Image & " >");

end Slot_Handles;
