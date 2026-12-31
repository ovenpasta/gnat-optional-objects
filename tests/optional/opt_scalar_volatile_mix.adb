--  More on opt_scalar_volatile_actual.adb: two volatile actuals, renamings,
--  overlays, null values, a name changed by the call

with Ada.Text_IO; use Ada.Text_IO; with System; use type System.Address;
procedure Opt_Scalar_Volatile_Mix is
   subtype On is null or Natural; subtype Oi is null or Integer;
   V : On := 5 with Volatile; At1 : Oi := 5 with Atomic;
   type Rec is record X : Integer := 0; V : On := 5; end record with Volatile;
   type Rp is access Rec;
   R1 : Rec; P1 : Rp := new Rec; Ad : System.Address;
   procedure Sw (X, Y : in out Integer) is T : constant Integer := X; begin X := Y; Y := T; end Sw;
   procedure P2 (X : in out Integer; Y : out Oi) is begin X := 8; Y := 9; end P2;
   procedure Pa (X : in out Integer) is begin P1 := new Rec'(1, 1); X := X + 1; end Pa;
   procedure Ck (N : Integer; B : Boolean) is begin if not B then Put_Line ("wrong" & N'Image); end if; end Ck;
begin
   V := 1; At1 := 2; Sw (V, At1); Ck (1, V = 2 and At1 = 1);
   P2 (At1, V); Ck (2, At1 = 8 and V = 9);
   declare R : On renames V; Q : Oi renames At1; begin
      Sw (R, Q); Ck (3, V = 8 and At1 = 9); R := null; Ck (4, V = null);
      Ad := R'Address; Ck (5, Ad = V'Address);
   end;
   V := null;
   begin Sw (V, At1); Ck (6, False); exception when Constraint_Error => Ck (7, V = null and At1 = 9); end;
   begin Sw (At1, V); Ck (8, False); exception when Constraint_Error => Ck (9, V = null and At1 = 9); end;
   V := 1; At1 := -4;
   begin Sw (V, At1); Ck (10, False); exception when Constraint_Error => Ck (11, V = 1); end;
   R1.V := 3; Sw (R1.V, R1.X); Ck (12, R1.V = 0 and R1.X = 3);
   declare Old : constant Rp := P1; begin Pa (P1.V); Ck (13, Old.V = 6 and P1.V = 1); end;
   declare O : On := 5 with Volatile, Address => V'Address; begin V := 7; Ck (14, O = 7); Sw (O, R1.X); Ck (15, V = 3); end;
   Put_Line ("done");
end Opt_Scalar_Volatile_Mix;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -O2 -gnatn
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata
--  OUTPUT: done
