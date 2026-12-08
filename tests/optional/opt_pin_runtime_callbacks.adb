--  Interference check (pins), review6/s/a01.adb and a22.adb: subprograms of
--  the run-time library that call user code supplied by the program (a
--  mapping function, an access-to-subprogram, a formal subprogram of a
--  generic instance) while they hold a by-reference actual that is a part
--  of the value of an optional object. The callback releases the object:
--  the actual is pinned (the call is not taken as free of user code), so
--  the release raises Program_Error inside the callback, and no freed
--  storage is read or written.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings.Wide_Fixed;
with Ada.Containers.Generic_Array_Sort;
with Opt_Pin_Rtcb_P; use Opt_Pin_Rtcb_P;
procedure Opt_Pin_Runtime_Callbacks is
   procedure Sort is new Ada.Containers.Generic_Array_Sort
     (Index_Type => Positive, Element_Type => Integer, Array_Type => Arr,
      "<" => Less);

   procedure Try (Case_Id : Positive) is
      N : Natural;
   begin
      X := (others => <>);
      Kill := True;
      case Case_Id is
         when 1 =>
            Ada.Strings.Fixed.Translate (X.S, Map'Access);
         when 2 =>
            N := Ada.Strings.Fixed.Index (X.S, "b", Mapping => Map'Access);
         when 3 =>
            N := Ada.Strings.Fixed.Count (X.S, "b", Map'Access);
         when 4 =>
            Translate (X.U, Map'Access);
         when 5 =>
            B64.Translate (X.BS, Map'Access);
         when 6 =>
            Ada.Strings.Wide_Fixed.Translate (X.W, Wide_Map'Access);
         when others =>
            Sort (X.A);
      end case;
      Put_Line (Case_Id'Image & " no exception");
   exception
      when E : Program_Error =>
         Put_Line (Case_Id'Image & " " & Exception_Message (E));
   end Try;

begin
   for Case_Id in 1 .. 7 loop
      Try (Case_Id);
   end loop;
   X := null;
end Opt_Pin_Runtime_Callbacks;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_rtcb_p.ads support/opt_pin_rtcb_p.adb
--  VALGRIND
--  OUTPUT:  1 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  5 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  6 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 System.Optional_Pins.Raise_In_Use: optional object is in use

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_rtcb_p.ads support/opt_pin_rtcb_p.adb
--  VALGRIND
--  OUTPUT:  1 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  5 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  6 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 System.Optional_Pins.Raise_In_Use: optional object is in use

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_pin_rtcb_p.ads support/opt_pin_rtcb_p.adb
--  VALGRIND
--  OUTPUT:  1 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  5 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  6 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 System.Optional_Pins.Raise_In_Use: optional object is in use

--  TEST: run -gnatX0 -gnata -O2
--  WITH: support/opt_pin_rtcb_p.ads support/opt_pin_rtcb_p.adb
--  VALGRIND
--  OUTPUT:  1 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  5 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  6 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  7 System.Optional_Pins.Raise_In_Use: optional object is in use
