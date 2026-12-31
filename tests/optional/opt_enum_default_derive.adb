--  An enumeration literal as the default of a parameter whose type includes
--  null: it is overloaded in the body, once a type is derived, but not in the
--  declaration, and the two defaults still conform

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Enum_Default_Derive is
   package Pk is
      type T is null or (Red, Green, Blue);

      procedure Put (X : out T; Y : T := Blue);
      function Get (Y : T := Pk.Green) return T;
      function Qual (Y : T := T'(Red)) return T;

      type D is new T;
   end Pk;

   package body Pk is
      procedure Put (X : out T; Y : T := Blue) is
      begin
         X := Y;
      end Put;

      function Get (Y : T := Green) return T is (Y);
      function Qual (Y : T := T'(Red)) return T is (Y);
   end Pk;

   X : Pk.T;
   Y : Pk.D;
begin
   Pk.Put (X);
   Pk.Put (Y);
   Put_Line (X'Image & " " & Y'Image & " " & Pk.T'(Pk.Get)'Image
             & " " & Pk.D'(Pk.Qual)'Image);
   Pk.Put (Y, null);
   Put_Line (Y'Image);
end Opt_Enum_Default_Derive;

--  TEST: run -gnatX0
--  OUTPUT: BLUE BLUE GREEN RED
--  OUTPUT: NULL
