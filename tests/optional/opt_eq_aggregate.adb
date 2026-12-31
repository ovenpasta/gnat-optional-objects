--  "=" with an aggregate and an overloaded function that returns T or null or
--  T: the equality of T, if it is visible (see opt_eq_aggregate_reject.adb)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Eq_Aggregate is
   package Q is
      type R is record
         A : Integer;
      end record;
   end Q;
   use type Q.R;
   function F return Q.R is
   begin
      Put ("R ");
      return (A => 1);
   end F;
   function F return null or Q.R is
   begin
      Put ("null or R ");
      return null;
   end F;
begin
   Put_Line (Boolean'Image (F = (A => 1)));
   Put_Line (Boolean'Image ((A => 2) /= F));
   Put_Line (Boolean'Image ("=" (F, (A => 1))));
end Opt_Eq_Aggregate;

--  TEST: run -gnatX0
--  OUTPUT: R TRUE
--  OUTPUT: R TRUE
--  OUTPUT: R TRUE
