--  Interference check, static rule (decision 5), review4/s/v01.adb (W5): an
--  optional component in a variant, passed by reference while the call may
--  change the discriminant (here through the other formal), is rejected: the
--  pins protect the value, not the optional object itself.

--  Discriminant-dependent optional component passed by reference while the
--  discriminant changes through another formal (RM 3.7.2(4) erroneous in
--  standard Ada): with optionals it becomes a write through a forged pointer.
with Ada.Text_IO; use Ada.Text_IO; with System.Storage_Elements; use System.Storage_Elements;
procedure Opt_Pin_Variant_Slot is
   type T is record
      Data : Integer := 0;
      Pad  : Integer := 0;
   end record;
   type Rec (K : Boolean := True) is record
      case K is
         when True  => Opt : null or T;
         when False => I : Long_Long_Integer := 0;
      end case;
   end record;
   R : Rec;
   Victim : aliased Integer := 1;
   procedure P (A : in out Rec; B : in out null or T) is
   begin
      A := (K => False, I => Long_Long_Integer (To_Integer (Victim'Address)));
      B.Data := 42;                      --  write through forged pointer
   end P;
begin
   R := (K => True, Opt => T'(Data => 1, Pad => 2));
   P (R, R.Opt);
   Put_Line ("Victim =" & Victim'Image);
end Opt_Pin_Variant_Slot;

--  TEST: error -gnatX0
--  EXPECT: is a component depending on a discriminant of a mutable object
--  ERRORS: 3
