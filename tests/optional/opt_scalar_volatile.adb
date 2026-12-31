--  An atomic or volatile scalar optional is read and written as a whole: a
--  reader never sees the value of one assignment with the flag of another

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Volatile is
   package Shared is
      Xat  : null or Integer := 1 with Atomic;
      Xfa  : null or Integer := 1 with Volatile_Full_Access;
      Stop : Boolean := False with Atomic;
      function Hidden return null or Integer;
   end Shared;

   package body Shared is
      Val : null or Integer := 77;
      function Hidden return null or Integer is (Val);
   begin
      Val := null;
   end Shared;
   use Shared;

   type Rec is record
      Xco : null or Integer with Atomic;
      Y   : Integer := 0;
   end record;
   type Vol_Rec is record
      Xvr : null or Integer;
   end record with Volatile;
   type Vol_Arr is array (1 .. 3) of null or Integer
     with Volatile_Components;

   Xvo  : null or Integer with Volatile;
   Xlo  : null or Long_Integer with Volatile;
   Ren  renames Xat;
   A, B : Rec;
   V    : Vol_Rec;
   T    : Vol_Arr;
   I    : Integer;
   J    : Integer := 2;

   task Writer is
      entry Start;
   end Writer;

   task body Writer is
   begin
      accept Start;

      --  Hidden has 77 in the value that is not meaningful

      while not Stop loop
         Xat := 1;
         Xat := Hidden;
         Xat := null;
      end loop;
   end Writer;

   procedure Check (Name : String; Value, Expected : Boolean) is
   begin
      if Value /= Expected then
         Put_Line ("wrong: " & Name);
      end if;
   end Check;

   procedure Set (X : in out null or Integer; To : Integer) is
   begin
      X := null;
      X := To;
   end Set;

   procedure Clear (X : out null or Integer) is
   begin
      X := null;
   end Clear;

   Torn : Natural := 0;
begin
   Check ("Xat", Xat = 1 and then 1 = Ren and then Xat /= null, True);
   Ren := null;
   Check ("Xat null", Xat = null, True);
   Xfa := Xat;
   Check ("Xfa null", Xfa = Xat, True);
   Xfa := 6;
   I := Xfa;
   Check ("Xfa", I = 6, True);
   Xvo := I;
   Check ("Xvo", Xvo = Xfa, True);
   Xvo := null;
   Check ("Xvo null", Xvo = null and then Xvo /= 6, True);
   Xlo := 2 ** 40;
   Check ("Xlo", Xlo = 2 ** 40, True);
   Xlo := null;
   Check ("Xlo null", Xlo = 2 ** 40, False);
   Check ("A = B", A = B, True);
   A.Xco := 4;
   Check ("A /= B", A = B, False);
   B.Xco := A.Xco;
   Check ("A = B, 4", A = B, True);
   V.Xvr := 5;
   I := V.Xvr;
   Check ("V", I = 5 and then V = V, True);
   T (J) := 8;
   I := T (J);
   Check ("T", I = 8 and then T (1) = null and then T = T, True);
   T (J) := null;
   Check ("T null", T (J) = null, True);
   Xat := (if J = 2 then 5 else null);
   Check ("if", Xat = 5, True);
   Xat := (case J is when 1 => 1, when 2 => null, when others => Xvo);
   Check ("case", Xat = null, True);
   Set (Xat, 9);
   Set (A.Xco, 10);
   Set (T (J), 11);
   Check ("Set", Xat = 9 and then A.Xco = 10 and then T (J) = 11, True);
   Clear (Xat);
   Clear (V.Xvr);
   Check ("Clear", Xat = null and then V.Xvr = null, True);

   begin
      I := Xat;
      Put_Line ("no exception");
   exception
      when Constraint_Error => Put_Line ("CE");
   end;

   Writer.Start;
   for K in 1 .. 200_000 loop
      begin
         I := Xat;

         if I /= 1 then
            Torn := Torn + 1;
         end if;
      exception
         when Constraint_Error => null;
      end;

      if Xat = 77 then
         Torn := Torn + 1;
      end if;
   end loop;
   Stop := True;
   Put_Line ("torn" & Torn'Image);
end Opt_Scalar_Volatile;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: CE
--  OUTPUT: torn 0

--  TEST: run -gnatX0 -gnatws -O2
--  OUTPUT: CE
--  OUTPUT: torn 0

--  TEST: run -gnatX0 -gnatws -gnatVa
--  OUTPUT: CE
--  OUTPUT: torn 0

--  TEST: compile -gnatX0 -gnatws -gnatG
--  EXPECT: xat := T
--  NOT-EXPECT: xat._v
--  NOT-EXPECT: xat._h :=
--  NOT-EXPECT: xfa._v
--  NOT-EXPECT: xvo._v
--  NOT-EXPECT: xvo._h :=
--  NOT-EXPECT: xlo._v
--  NOT-EXPECT: xlo._h :=
--  NOT-EXPECT: ren._h :=
--  NOT-EXPECT: xco._v
--  NOT-EXPECT: xco._h
--  NOT-EXPECT: xvr._v
--  NOT-EXPECT: xvr._h =
--  NOT-EXPECT: t (j)._v
--  NOT-EXPECT: t (j)._h :=
