--  A null operand of a predefined operator other than "=" and "/=" raises
--  Constraint_Error; each operand is evaluated at most once

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Predef_Ops_Null is
   type Bits is mod 256;
   type Fix is delta 0.25 range -50.0 .. 50.0;
   type Num is null or range 0 .. 50;

   Raised : Natural := 0;
   Tests  : Natural := 0;
   Calls  : Natural := 0;

   procedure Try (P : not null access procedure) is
   begin
      Tests := Tests + 1;
      P.all;
      Put_Line ("not raised:" & Tests'Image);
   exception
      when Constraint_Error => Raised := Raised + 1;
   end Try;

   generic
      type R is private;
      with function Op return R;
   procedure Check;

   procedure Check is
      procedure Call is
         V : constant R := Op;
         pragma Unreferenced (V);
      begin
         null;
      end Call;
   begin
      Try (Call'Access);
   end Check;

   function Get (V : null or Integer) return null or Integer is
   begin
      Calls := Calls + 1;
      return V;
   end Get;

   I  : null or Integer;
   K  : Integer := 6;
   F  : null or Float;
   M  : null or Bits;
   B  : null or Boolean;
   Q  : null or Fix;
   N  : Num;
   NN : null or Integer := 3;

   function I01 return Integer is (I + K);
   function I02 return Integer is (K - I);
   function I03 return Integer is (I * NN);
   function I04 return Integer is (NN / I);
   function I05 return Integer is (I mod 2);
   function I06 return Integer is (7 rem I);
   function I07 return Integer is (I ** 2);
   function I08 return Integer is (2 ** I);
   function I09 return Integer is (abs I);
   function I10 return Integer is (-I);
   function I11 return Integer is (+I);
   function I12 return Integer is (Get (I) + 1);
   function I13 return Integer is (Get (NN) * Get (I));
   function I14 return Integer is (Integer (N + 1));
   function I15 return Integer is (K + 2 * (I + 1));
   function L01 return Boolean is (I < K);
   function L02 return Boolean is (K <= I);
   function L03 return Boolean is (I > 3);
   function L04 return Boolean is (I >= I);
   function L05 return Boolean is (F < 1.0);
   function L06 return Boolean is (B and True);
   function L07 return Boolean is (False and B);
   function L08 return Boolean is (True or B);
   function L09 return Boolean is (B xor B);
   function L10 return Boolean is (not B);
   function L11 return Boolean is (Q < 1.0);
   function L12 return Boolean is (N > 3);
   function R01 return Float is (F * 2.0);
   function R02 return Float is (F ** 2);
   function M01 return Bits is (M and 3);
   function M02 return Bits is (not M);
   function M03 return Bits is (M + 1);
   function X01 return Fix is (Q * 2);
   function X02 return Fix is (Q * Q);

   procedure T01 is new Check (Integer, I01);
   procedure T02 is new Check (Integer, I02);
   procedure T03 is new Check (Integer, I03);
   procedure T04 is new Check (Integer, I04);
   procedure T05 is new Check (Integer, I05);
   procedure T06 is new Check (Integer, I06);
   procedure T07 is new Check (Integer, I07);
   procedure T08 is new Check (Integer, I08);
   procedure T09 is new Check (Integer, I09);
   procedure T10 is new Check (Integer, I10);
   procedure T11 is new Check (Integer, I11);
   procedure T12 is new Check (Integer, I12);
   procedure T13 is new Check (Integer, I13);
   procedure T14 is new Check (Integer, I14);
   procedure T15 is new Check (Integer, I15);
   procedure U01 is new Check (Boolean, L01);
   procedure U02 is new Check (Boolean, L02);
   procedure U03 is new Check (Boolean, L03);
   procedure U04 is new Check (Boolean, L04);
   procedure U05 is new Check (Boolean, L05);
   procedure U06 is new Check (Boolean, L06);
   procedure U07 is new Check (Boolean, L07);
   procedure U08 is new Check (Boolean, L08);
   procedure U09 is new Check (Boolean, L09);
   procedure U10 is new Check (Boolean, L10);
   procedure U11 is new Check (Boolean, L11);
   procedure U12 is new Check (Boolean, L12);
   procedure V01 is new Check (Float, R01);
   procedure V02 is new Check (Float, R02);
   procedure W01 is new Check (Bits, M01);
   procedure W02 is new Check (Bits, M02);
   procedure W03 is new Check (Bits, M03);
   procedure Z01 is new Check (Fix, X01);
   procedure Z02 is new Check (Fix, X02);

   R : null or Integer := 9;

begin
   T01; T02; T03; T04; T05; T06; T07; T08; T09; T10; T11;
   T12; Put (Calls'Image); T13; Put (Calls'Image); T14; T15;
   U01; U02; U03; U04; U05; U06; U07; U08; U09; U10; U11; U12;
   V01; V02; W01; W02; W03; Z01; Z02;
   Put_Line (Raised'Image & " of" & Tests'Image);

   --  The target is not changed

   begin
      R := R + I;
      Put_Line ("not raised");
   exception
      when Constraint_Error => Put_Line (Integer'Image (Integer (R)));
   end;
end Opt_Predef_Ops_Null;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  1 3 34 of 34
--  OUTPUT:  9
