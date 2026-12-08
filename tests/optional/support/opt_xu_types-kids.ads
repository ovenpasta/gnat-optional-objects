--  Helper for opt_xu_main.adb: a child unit with optional components of
--  types of its parent and of String

package Opt_Xu_Types.Kids is
   type Box is record
      R : null or Rec;
      N : null or Node;
      T : null or String;
   end record;

   function Mk (I : Integer; T : String) return Box;
end Opt_Xu_Types.Kids;
