--  Helper for opt_xu_main.adb: a record type and an array type with
--  optional components of types of other units, and library-level objects
--  (unit C of the cross-unit tests)

with Opt_Xu_Types;

package Opt_Xu_Hold is
   type Holder is record
      V : null or Opt_Xu_Types.Rec;
      N : null or String;
   end record;

   type Row is array (1 .. 3) of null or String;

   G  : null or String;
   GR : Row;
end Opt_Xu_Hold;
