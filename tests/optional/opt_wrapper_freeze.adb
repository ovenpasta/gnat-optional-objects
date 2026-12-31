--  An array or a variant record with components null or T is frozen by an
--  object or 'Size before T, which is declared in a nested package: the
--  slice assignment procedure of the array and the equality function of the
--  record do not freeze T in their bodies.

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: slice 1 1 3
--  OUTPUT: table 5 1 TRUE
--  OUTPUT: variant TRUE FALSE FALSE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  VALGRIND
--  OUTPUT: slice 1 1 3
--  OUTPUT: table 5 1 TRUE
--  OUTPUT: variant TRUE FALSE FALSE

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Wrapper_Freeze is

   package A is
      type T is record
         P : Integer := 1;
      end record;

      type Table is array (1 .. 2) of Integer;
   end A;

   type Arr is array (1 .. 3) of null or A.T;
   Object : Arr;

   type Tables is array (1 .. 2) of null or A.Table;
   Size_Known : constant Boolean := Tables'Size > 0;

   type Variant (K : Boolean := True) is record
      case K is
         when True =>
            C : null or A.Table;
         when False =>
            null;
      end case;
   end record;
   V : Variant;

   Y : A.T;
   W : Variant;
   U : Tables := (1 => A.Table'(5, 6), 2 => null);

begin
   Object := (1 => Y, 2 => A.T'(P => 3), 3 => null);
   Object (2 .. 3) := Object (1 .. 2);
   Put_Line ("slice" & Object (1).P'Image & Object (2).P'Image
             & Object (3).P'Image);

   U (2 .. 2) := U (1 .. 1);
   U (1) := null;
   Put_Line ("table" & U (2) (1)'Image & Boolean'Pos (Size_Known)'Image & " "
             & Boolean'Image (U (1) = null));

   V.C := A.Table'(1, 2);
   W.C := A.Table'(1, 2);
   Put ("variant " & Boolean'Image (V = W));
   W.C := A.Table'(1, 3);
   Put (" " & Boolean'Image (V = W));
   W.C := null;
   Put_Line (" " & Boolean'Image (V = W));
end Opt_Wrapper_Freeze;
