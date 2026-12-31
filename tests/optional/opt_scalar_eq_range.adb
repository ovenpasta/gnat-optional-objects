--  X = V, V being outside of the range of T: False, as for a value of T. The
--  operands of the predefined equality are of the base type of T.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Eq_Range is
   type T is range 1 .. 10;
   type Mo is mod 7;
   type En is (R, G, B);
   type Ne is new En range R .. G;
   type Fl is digits 6 range 0.0 .. 1.0;
   type Fx is delta 0.25 range 0.0 .. 10.0;
   type Ch is new Character range 'a' .. 'c';
   type Nt is new Natural;
   type Ev is range 1 .. 100 with Dynamic_Predicate => Ev mod 2 = 0;
   type Rec is record
      C : null or T := 3;
   end record;
   subtype T_Base is T'Base;

   X    : null or T  := 5;
   Null_X : null or T;
   XM   : null or Mo := 3;
   XE   : null or Ne := R;
   XF   : null or Fl := 0.5;
   XX   : null or Fx := 1.0;
   XC   : null or Ch := 'a';
   XN   : null or Nt := 1;
   XV   : null or Ev := 4;
   Z    : Rec;
   Eleven : T'Base := 11;
   Calls  : Natural := 0;

   function K return T'Base is
   begin
      Calls := Calls + 1;
      return 12;
   end K;

   procedure Check (Name : String; Value, Expected : Boolean) is
   begin
      if Value /= Expected then
         Put_Line ("wrong: " & Name);
      end if;
   end Check;

begin
   Check ("X = 11", X = 11, False);
   Check ("X /= 11", X /= 11, True);
   Check ("11 = X", 11 = X, False);
   Check ("11 /= X", 11 /= X, True);
   Check ("X = 0", X = 0, False);
   Check ("X = -5", X = -5, False);
   Check ("X = 5", X = 5, True);
   Check ("null = 11", Null_X = 11, False);
   Check ("null /= 11", Null_X /= 11, True);
   Check ("X = Eleven", X = Eleven, False);
   Check ("X = Eleven - 6", X = Eleven - 6, True);
   Check ("X = K", X = K, False);
   Check ("K /= X", K /= X, True);
   Check ("Z.C = 11", Z.C = 11, False);
   Check ("X = T'Base'(12)", X = T'Base'(12), False);
   Check ("X = (if)", X = (if Eleven = 11 then 11 else 5), False);
   Check ("some", (for some J in T_Base range 0 .. 20 => X = J), True);
   Check ("XM = 6", XM = 6, False);
   Check ("XE = B", XE = B, False);
   Check ("XE /= B", XE /= B, True);
   Check ("XF = 2.0", XF = 2.0, False);
   Check ("XF = -1.0", XF = -1.0, False);
   Check ("XF = 0.5", XF = 0.5, True);
   Check ("XX = 20.0", XX = 20.0, False);
   Check ("XC = 'z'", XC = 'z', False);
   Check ("XN = -1", XN = -1, False);
   Check ("XV = 3", XV = 3, False);
   Check ("XV = 4", XV = 4, True);
   Check ("X in T", X in T, True);
   Check ("X not in null | T", X not in null | T, False);
   Check ("null in T", Null_X in T, False);

   --  A qualified expression is checked

   begin
      Check ("T'(Eleven)", X = T'(Eleven), True);
      Put_Line ("no exception");
   exception
      when Constraint_Error => Put_Line ("CE");
   end;

   Put_Line ("calls" & Calls'Image);
end Opt_Scalar_Eq_Range;

--  TEST: run -gnatX0
--  OUTPUT: CE
--  OUTPUT: calls 2

--  TEST: run -gnatX0 -O2
--  OUTPUT: CE
--  OUTPUT: calls 2

--  TEST: run -gnatX0 -gnatVa
--  OUTPUT: CE
--  OUTPUT: calls 2
