--  "=" and "/=" with a constant whose value is statically null: legal, unlike
--  the other predefined operators with such an operand

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Predef_Eq_Null is
   type W is null or range 1 .. 10;
   type Mod_8 is mod 256;
   type Fix is delta 0.25 range -9.0 .. 9.0;
   type Dec is delta 0.1 digits 5;
   type Color is (Red, Green);

   CI : constant null or Integer := null;
   CS : constant null or Positive := null;
   CW : constant W := null;
   CF : constant null or Float := null;
   CM : constant null or Mod_8 := null;
   CX : constant null or Fix := null;
   CD : constant null or Dec := null;
   CB : constant null or Boolean := null;
   CC : constant null or Character := null;
   CE : constant null or Color := null;

   One   : constant := 1;
   K     : constant Integer := 1;
   Five  : constant null or Integer := 5;
   V     : Integer := 1;
   Bad   : Natural := 0;
   Tests : Natural := 0;

   Eq : constant Boolean := CI = 1;
   Ne : constant Boolean := 1 /= CI;

   procedure Check (Equal, Not_Equal : Boolean);
   --  Equal and Not_Equal are the results of "=" and "/=" for a null operand
   --  and a value

   procedure Check (Equal, Not_Equal : Boolean) is
   begin
      Tests := Tests + 1;

      if Equal or not Not_Equal then
         Bad := Bad + 1;
         Put_Line ("wrong:" & Tests'Image);
      end if;
   end Check;

begin
   Check (CI = 1,     CI /= 1);
   Check (1 = CI,     1 /= CI);
   Check (CI = One,   One /= CI);
   Check (CI = K,     K /= CI);
   Check (CI = V,     V /= CI);
   Check (CI = Five,  Five /= CI);
   Check (CI = 1 + 1, CI /= -1);
   Check (CS = 1,     CS /= 1);
   Check (CW = 3,     3 /= CW);
   Check (CF = 1.0,   1.0 /= CF);
   Check (CM = 3,     3 /= CM);
   Check (CX = 1.0,   1.0 /= CX);
   Check (CD = 1.0,   1.0 /= CD);
   Check (CB = True,  False /= CB);
   Check (CC = 'a',   'a' /= CC);
   Check (CE = Red,   Red /= CE);
   Check (Eq, Ne);

   --  Two null operands

   Check (CI /= CI, CI = CI);
   Check (CW /= null, null = CW);

   --  As part of other expressions

   Check (not (CI /= 1), not (CI = 1));
   Check (CI = 1 or CW = 1, CI /= 1 and CW /= 1);
   Check ((if CF = 1.0 then True else CM = 1),
          (if CF /= 1.0 then CM /= 1 else False));

   if CI = 1 then
      Put_Line ("equal");
   elsif CW /= 1 then
      Put_Line ("not equal");
   end if;

   while CI = 1 loop
      Put_Line ("loop");
      exit;
   end loop;

   pragma Assert (CI /= 1);

   Put_Line (Tests'Image & Bad'Image);
end Opt_Predef_Eq_Null;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: not equal
--  OUTPUT:  22 0
