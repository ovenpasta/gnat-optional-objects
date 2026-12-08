--  Interference check (pins), review6/s/a08.adb and a16.adb: an elementary
--  actual of mode in that is a part of the value of an optional object is
--  read before the call (no pin needed) only if it is passed by copy. When
--  it is passed by reference (explicitly aliased formal, convention
--  Fortran, mechanism Reference), the callee that releases the object gets
--  Program_Error. Passed by copy, the value read before the call is used
--  and the release succeeds.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Opt_Pin_Byref_P; use Opt_Pin_Byref_P;
procedure Opt_Pin_Byref_Elementary is
   R : Integer;
begin
   for Case_Id in 1 .. 5 loop
      X := (F => 1, A => (others => 1));
      begin
         case Case_Id is
            when 1 => P_Aliased (X.A (5));
            when 2 => R := G_Aliased (X.F); Put_Line ("G_Aliased" & R'Image);
            when 3 => P_Fortran (X.A (5));
            when 4 => P_Mech (X.A (5));
            when others => R := G_Copy (X.F); Put_Line ("G_Copy" & R'Image);
         end case;
         Put_Line (Case_Id'Image & " no exception");
      exception
         when E : Program_Error =>
            Put_Line (Case_Id'Image & " " & Exception_Message (E));
      end;
   end loop;
   X := null;
end Opt_Pin_Byref_Elementary;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_byref_p.ads support/opt_pin_byref_p.adb
--  VALGRIND
--  OUTPUT:  1 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: G_Copy 1
--  OUTPUT:  5 no exception

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_byref_p.ads support/opt_pin_byref_p.adb
--  VALGRIND
--  OUTPUT:  1 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  2 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  3 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:  4 System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: G_Copy 1
--  OUTPUT:  5 no exception
