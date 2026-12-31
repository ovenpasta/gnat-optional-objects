--  Conversions of optional scalars as actuals of mode in out and out: the
--  value is converted and checked in both directions, the variable is not
--  changed if a check fails, and its name is evaluated once

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Conv_View is
   type Col is (Red, Green, Blue);
   type Rep is new Col;
   for Rep use (3, 5, 100);
   type Tw is new Integer;
   subtype Dig is Long_Integer range 0 .. 9;
   subtype Opt_Int is null or Integer;
   subtype Opt_Nat is null or Natural;
   subtype Opt_Dig is null or Dig;
   subtype Opt_Tw  is null or Tw;
   subtype Opt_Flt is null or Float;
   subtype Opt_Col is null or Col;
   subtype Opt_Rep is null or Rep;
   type Der is new Opt_Int;
   type Vec is array (1 .. 3) of Opt_Dig;
   type Rec is record C : Opt_Dig; end record;
   subtype Opt_Rec is null or Rec;

   Bad, Calls : Natural := 0;

   procedure Check (Name : String; Cond : Boolean) is
   begin
      if not Cond then
         Bad := Bad + 1;
         Put_Line ("BAD " & Name);
      end if;
   end Check;

   function Two return Integer is
   begin
      Calls := Calls + 1;
      return 2;
   end Two;

   --  null -> 4.4, 5 -> null, others -> 77

   procedure Io (Z : in out Opt_Flt) is
   begin
      if Z = null then Z := 4.4; elsif Z = 5.0 then Z := null; else Z := 77.0; end if;
   end Io;

   procedure Nat_Io (Z : in out Opt_Nat) is
   begin
      Z := (if Z = null then 4 else null);
   end Nat_Io;

   --  The initial value of an out parameter is that of the actual

   procedure Tw_Out (Z : out Opt_Tw) is
   begin
      if Z = 3 then Z := 8; elsif Z = 8 then Z := null; end if;
   end Tw_Out;

   procedure Rep_Out (Z : out Opt_Rep) is
   begin
      if Z = Green then Z := Blue; elsif Z = Blue then Z := null; end if;
   end Rep_Out;

   package K is
      type T is tagged null record;
      procedure P (A : T; Z : in out Opt_Flt);
      type D is new T with null record;
   end K;
   package body K is
      procedure P (A : T; Z : in out Opt_Flt) is begin Io (Z); end P;
   end K;

   protected Q is
      procedure P (Z : in out Opt_Flt);
   end Q;
   protected body Q is
      procedure P (Z : in out Opt_Flt) is begin Io (Z); end P;
   end Q;

   N : Opt_Dig := 5;
   X : Opt_Int := 3;
   C : Opt_Col := Green;
   D : Der := Der (Opt_Int'(3));
   V : Vec := (1, 5, 3);
   R : Opt_Rec := (C => 5);
   A : K.D;
begin
   Io (Opt_Flt (N));           Check ("to null", N = null);
   Io (Opt_Flt (N));           Check ("from null", N = 4);

   begin
      Io (Opt_Flt (N));        Check ("out of range", False);
   exception
      when Constraint_Error => Check ("unchanged", N = 4);
   end;

   begin
      X := -3;
      Nat_Io (Opt_Nat (X));    Check ("in range", False);
   exception
      when Constraint_Error => Check ("unchanged in", X = -3);
   end;

   X := 3;
   Tw_Out (Opt_Tw (X));        Check ("out", X = 8);
   Tw_Out (Opt_Tw (X));        Check ("out null", X = null);
   Tw_Out (Opt_Tw (X));        Check ("out, not assigned", X = null);
   Rep_Out (Opt_Rep (C));      Check ("out enumeration", C = Blue);
   Rep_Out (Opt_Rep (C));      Check ("out enumeration, null", C = null);

   Io (Opt_Flt (V (Two)));     Check ("name", V = (1, null, 3));
   Check ("name evaluated once", Calls = 1);
   Io (Opt_Flt (R.C));         Check ("boxed", R.C = null);
   Nat_Io (Opt_Nat (D));       Check ("derived", Opt_Int (D) = null);
   Nat_Io (Opt_Nat (D));       Check ("derived, null", Opt_Int (D) = 4);

   N := 5;
   K.P (K.T'Class (A), Opt_Flt (N));  Check ("dispatching", N = null);
   Q.P (Opt_Flt (N));          Check ("protected", N = 4);

   Put_Line ("done" & Bad'Image);
end Opt_Scalar_Conv_View;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: done 0

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: done 0

--  TEST: run -gnatX0 -gnata -O2 -gnatN
--  OUTPUT: done 0

--  TEST: run -gnatX0 -gnatVa -gnata -O1
--  OUTPUT: done 0
