--  The value part of a null scalar optional is not a value: whatever the
--  Default_Value of the type is, null does not evaluate the predicate, and
--  does not fail because the default does not satisfy it.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Null_Default_Value is
   Calls : Natural := 0;

   function Check (X : Integer) return Boolean is
   begin
      Calls := Calls + 1;
      return X > 0;
   end Check;

   type V is range 0 .. 100
     with Default_Value => 0, Dynamic_Predicate => Check (Integer (V));
   type W is range 0 .. 100
     with Default_Value => 7, Dynamic_Predicate => Check (Integer (W));

   generic
      type Item is private;
      Nul  : Item;
      Val : Item;
      with function Make (Is_Null : Boolean) return Item;
      with procedure Reset (X : out Item);
      with procedure Test (X : Item; Expect_Null : Boolean);
   procedure Run (Name : String);

   procedure Run (Name : String) is
      type Arr is array (Positive range <>) of Item;
      type Rec is record
         A : Item;
         B : Item := Nul;
         C : Arr (1 .. 2);
      end record;
      type Ref is access Item;
      X  : Item;  --  null by default
      pragma Warnings (Off, X);
      Y  : Item := Val;
      R  : Rec;
      R2 : Rec := (Nul, others => <>);
      A  : Arr := (1 .. 3 => <>);
      P  : Ref := new Item'(Nul);
      Q  : Ref := new Item;
   begin
      Calls := 0;
      Test (X, True);
      Test (Make (True), True);
      Y := Make (True);
      Test (Y, True);
      Y := Val;
      Reset (Y);
      Test (Y, True);
      Test (R.A, True);
      Test (R.B, True);
      Test (R.C (2), True);
      R := (Val, Val, (Val, Val));
      R := (others => <>);
      Test (R.A, True);
      Test (R2.B, True);
      A := (1 => Val, others => Nul);
      Test (A (1), False);
      Test (A (3), True);
      Test (P.all, True);
      Test (Q.all, True);
      Put_Line (Name & Calls'Image);
   end Run;

   procedure Fail (Bad : Boolean) is
   begin
      if Bad then
         Put_Line ("wrong value");
      end if;
   end Fail;

   subtype Ov is null or V;
   subtype Ow is null or W;

   function Make (N : Boolean) return Ov is (if N then null else 3);
   function Make (N : Boolean) return Ow is (if N then null else 3);
   procedure Reset (X : out Ov) is begin X := null; end Reset;
   procedure Reset (X : out Ow) is begin X := null; end Reset;
   procedure Test (X : Ov; N : Boolean) is
   begin Fail ((X = null) xor N); end Test;
   procedure Test (X : Ow; N : Boolean) is
   begin Fail ((X = null) xor N); end Test;

   procedure Run_V is new Run (Ov, null, 3, Make, Reset, Test);
   procedure Run_W is new Run (Ow, null, 3, Make, Reset, Test);

   type Arr_V is array (1 .. 3) of Ov;
   type Arr_W is array (1 .. 3) of Ow;
   type Rec is record
      A, B : Ov;
      C    : Ow := null;
   end record;
   type Ref is access Ov;
   Av : Arr_V := (others => null);
   Aw : Arr_W := (1 => 2, others => null);
   R  : Rec := (null, null, null);
   P  : Ref := new Ov'(null);
   N  : Integer;
begin
   Av := (null, 4, null);
   N := Calls;
   Test (Ov'(null), True);
   Test (Ow'(null), True);
   R := (A | B => null, C => null);
   R := (A | B | C => <>);
   Test (Av (1), True);
   Test (Av (2), False);
   Test (Aw (1), False);
   Test (Aw (2), True);
   Test (R.A, True);
   Test (P.all, True);
   P.all := null;
   Test (Ov'(if N = 1000 then 4 else null), True);
   Put_Line ("direct" & Integer'Image (Calls - N));
   Run_V ("null or V");
   Run_W ("null or W");
end Opt_Null_Default_Value;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: direct 0
--  OUTPUT: null or V 0
--  OUTPUT: null or W 0

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: direct 0
--  OUTPUT: null or V 0
--  OUTPUT: null or W 0

--  TEST: run -gnatX0 -gnata -gnatVa -gnatE
--  OUTPUT: direct 0
--  OUTPUT: null or V 0
--  OUTPUT: null or W 0
