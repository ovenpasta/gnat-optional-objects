--  null or S named in several units, S of another unit or with nonstatic
--  bounds; null ranges, loops, discriminants and parameters in the bounds;
--  static matching

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Scalar_Sub_P; use Opt_Scalar_Sub_P;
procedure Opt_Scalar_Sub_Unit is
   Neg  : null or Integer := Id (-1);
   Big  : null or Integer := Id (1000);
   Five : null or Integer := Id (5);
   Nul  : null or Integer;

   generic
      with procedure Run;
   procedure Try (Name : String; Raises : Boolean);

   procedure Try (Name : String; Raises : Boolean) is
   begin
      Run;
      if Raises then
         Put_Line ("no exception: " & Name);
      end if;
   exception
      when Constraint_Error =>
         if not Raises then
            Put_Line ("exception: " & Name);
         end if;
   end Try;

   procedure Check (Name : String; Ok : Boolean) is
   begin
      if not Ok then
         Put_Line ("wrong: " & Name);
      end if;
   end Check;

   --  Another name of the same subtypes

   procedure Nat_2 (X : null or Natural) is null;
   type Acc_2 is access procedure (X : null or Natural);
   Ptr   : Acc_2 := Nat_2'Access;
   Ptr_2 : Acc   := Nat'Access;

   type Nat_Array is array (1 .. 2) of null or Natural;
   type Opt_Array is array (1 .. 2) of Opt_Nat;
   Na : Nat_Array := (1, null);
   Oa : Opt_Array := Opt_Array (Na);

   --  Renamings

   subtype Opt_Int is null or Integer;
   R1 : Opt_Int renames V1;
   R2 : Opt_Nat renames Oa (1);

   procedure P1 is begin V1 := Neg; end P1;
   procedure P2 is begin V2 := Big; end P2;
   procedure P3 is begin V3 := Neg; end P3;
   procedure P4 is begin V4 := Big; end P4;
   procedure P5 is
   begin
      V1 := Five; V2 := Five; V3 := Five; V4 := Five;
      V1 := Nul;  V2 := Nul;  V3 := Nul;  V4 := Nul;
   end P5;
   procedure P6 is X : null or Integer := Get (Neg); begin null; end P6;
   procedure P7 is begin Set (V2, Big); end P7;
   procedure P8 is begin Ptr (Neg); end P8;
   procedure P11 is begin Ptr_2 (Neg); end P11;
   procedure P9 is begin R1 := Neg; end P9;
   procedure P10 is begin R2 := Neg; end P10;

   procedure T1 is new Try (P1);
   procedure T2 is new Try (P2);
   procedure T3 is new Try (P3);
   procedure T4 is new Try (P4);
   procedure T5 is new Try (P5);
   procedure T6 is new Try (P6);
   procedure T7 is new Try (P7);
   procedure T8 is new Try (P8);
   procedure T9 is new Try (P9);
   procedure T10 is new Try (P10);
   procedure T11 is new Try (P11);

   --  Bounds from parameters, a null range

   procedure Bounds (Low, High : Integer; X : null or Integer) is
      subtype S is Integer range Low .. High;
      A : null or S := X;
      B : null or Integer range Low .. High;
      type R is record
         C : null or S;
      end record;
      Rv : R;
   begin
      B := A;
      Rv.C := B;
      Check ("bounds", A = X and then B = X and then Rv = (C => X));
   end Bounds;

   procedure B1 is begin Bounds (1, 10, Five); end B1;
   procedure B2 is begin Bounds (6, 10, Five); end B2;
   procedure B3 is begin Bounds (10, 1, Five); end B3;
   procedure B4 is begin Bounds (10, 1, null); end B4;
   procedure U1 is new Try (B1);
   procedure U2 is new Try (B2);
   procedure U3 is new Try (B3);
   procedure U4 is new Try (B4);

   --  Bounds from a loop parameter and from a discriminant

   Count : Natural := 0;

   type D (N : Integer) is null record;
   procedure Disc (X : D; Y : null or Integer) is
      Z : null or Integer range 1 .. X.N := Y;
   begin
      Check ("disc", Z = Y);
   end Disc;
   procedure D1 is begin Disc ((N => 5), Five); end D1;
   procedure D2 is begin Disc ((N => 4), Five); end D2;
   procedure V1x is new Try (D1);
   procedure V2x is new Try (D2);

   --  Actuals of a private formal type, a generic with a bound

   function To_Nat (X : null or Integer) return Opt_Nat is (X);
   package I1 is new Gen (Opt_Nat, To_Nat);
   package I2 is new Gen_Low (3);
   procedure G1 is begin I1.Put (Neg); end G1;
   procedure G2 is begin I1.Put (Five); I1.Put (null); end G2;
   procedure G3 is begin I2.Put (Neg); end G3;
   procedure G4 is begin I2.Put (Five); end G4;
   procedure G5 is begin I2.Put (Big); end G5;
   procedure W1 is new Try (G1);
   procedure W2 is new Try (G2);
   procedure W3 is new Try (G3);
   procedure W4 is new Try (G4);
   procedure W5 is new Try (G5);

   R : Rec;
begin
   Check ("initial", V1 = 1 and then V2 = 2 and then V3 = 3 and then V4 = 4
                     and then R.A = null and then R.B = 5);
   T1 ("1", True);
   T2 ("2", True);
   T3 ("3", True);
   T4 ("4", True);
   Check ("unchanged", V1 = 1 and then V2 = 2 and then V3 = 3
                       and then V4 = 4);
   T5 ("5", False);
   T6 ("6", True);
   T7 ("7", True);
   T8 ("8", True);
   T9 ("9", True);
   T10 ("10", True);
   T11 ("11", True);
   U1 ("bounds 1", False);
   U2 ("bounds 2", True);
   U3 ("bounds 3", True);
   U4 ("bounds 4", False);

   for J in 1 .. 10 loop
      declare
         X : null or Integer range J .. 10;
      begin
         X := Five;
         Count := Count + 1;
         Check ("loop", X = 5 and then J <= 5);
      exception
         when Constraint_Error => Check ("loop exc", J > 5);
      end;
   end loop;
   Check ("count", Count = 5);

   V1x ("disc 1", False);
   V2x ("disc 2", True);
   W1 ("gen 1", True);
   W2 ("gen 2", False);
   W3 ("gen 3", True);
   W4 ("gen 4", False);
   Check ("gen low", I2.V = 5 and then I2.W = 5);
   W5 ("gen 5", True);

   --  The value outside of S is compared, not converted

   V1 := 7;
   Check ("eq", V1 /= -1 and then V1 /= Neg and then not (V1 = -5)
                and then V1 = Integer'(7));
   Check ("in", V1 in Natural and then V1 in null | Natural
                and then V1 not in null);
   V1 := null;
   Check ("in null", V1 not in Natural and then V1 in null | Natural
                     and then V1 in Opt_Nat);
   Put_Line ("done");
end Opt_Scalar_Sub_Unit;

--  TEST: run -gnatX0
--  WITH: support/opt_scalar_sub_p.ads support/opt_scalar_sub_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -gnateV
--  WITH: support/opt_scalar_sub_p.ads support/opt_scalar_sub_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_scalar_sub_p.ads support/opt_scalar_sub_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_scalar_sub_p.ads support/opt_scalar_sub_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -O1 -gnatN
--  WITH: support/opt_scalar_sub_p.ads support/opt_scalar_sub_p.adb
--  OUTPUT: done
