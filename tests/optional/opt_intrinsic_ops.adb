--  Intrinsic operators and functions with optional operands: the operands are
--  converted to the types of the formal parameters, with a null check, for
--  imported operators, the operators of System.Storage_Elements, shifts,
--  renamings, instances and instances of Unchecked_Conversion

with Ada.Text_IO;             use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with Interfaces;              use Interfaces;
with System;                  use System;
with System.Storage_Elements; use System.Storage_Elements;

procedure Opt_Intrinsic_Ops is
   package P is
      type Priv is private;
      function "+" (A, B : Priv) return Priv;
      function "-" (A : Priv) return Priv;
      function ">" (A, B : Priv) return Boolean;
      function Val (I : Integer) return Priv;
      function Int (X : Priv) return Integer;
   private
      type Priv is new Integer;
      pragma Import (Intrinsic, "+");
      pragma Import (Intrinsic, "-");
      pragma Import (Intrinsic, ">");
   end P;

   package body P is
      function Val (I : Integer) return Priv is (Priv (I));
      function Int (X : Priv) return Integer is (Integer (X));
   end P;
   use P;

   type T is range -1000 .. 1000;
   type Small is range -100 .. 100 with Size => 8;
   function "+" (A, B : T) return T with Import, Convention => Intrinsic;
   function "-" (A : T) return T with Import, Convention => Intrinsic;
   function "abs" (A : T) return T with Import, Convention => Intrinsic;
   function "<" (A, B : T) return Boolean
     with Import, Convention => Intrinsic;
   function "*" (A : T; B : Small) return T
     with Import, Convention => Intrinsic;

   type M16 is mod 2 ** 16;
   function Shift_Left (V : M16; N : Natural) return M16
     with Import, Convention => Intrinsic;
   function Rotate_Right (V : M16; N : Natural) return M16
     with Import, Convention => Intrinsic;

   function To_I8 is new Ada.Unchecked_Conversion (Unsigned_8, Integer_8);
   function "not" is new Ada.Unchecked_Conversion (Unsigned_8, Integer_8);

   function Add (A : Address; B : Storage_Offset) return Address renames "+";
   function "&" (A : Address; B : Storage_Offset) return Address renames "+";
   function "*" (A : Address; B : Storage_Offset) return Address renames "-";
   function Less (A, B : T) return Boolean renames "<";
   function Shl (V : Unsigned_8; N : Natural) return Unsigned_8
     renames Interfaces.Shift_Left;

   A : constant Address := To_Address (100);
   V : constant T := 50;

   procedure Put (X : Integer);
   procedure Put (X : Address);
   procedure Put (X : Boolean);

   procedure Put (X : Integer) is
   begin
      Put (X'Image);
   end Put;

   procedure Put (X : Address) is
   begin
      Put (To_Integer (X)'Image);
   end Put;

   procedure Put (X : Boolean) is
   begin
      Put (if X then " T" else " F");
   end Put;

   Raised : Natural := 0;

   procedure Run
     (Off  : null or Storage_Offset;
      Addr : null or Address;
      X    : null or T;
      S    : null or Small;
      Pr   : null or Priv;
      By   : null or Unsigned_8;
      Mo   : null or M16;
      Amt  : null or Natural);
   --  Evaluate every operation; count those that raise Constraint_Error

   procedure Run
     (Off  : null or Storage_Offset;
      Addr : null or Address;
      X    : null or T;
      S    : null or Small;
      Pr   : null or Priv;
      By   : null or Unsigned_8;
      Mo   : null or M16;
      Amt  : null or Natural)
   is
      function Over return null or Storage_Offset is (Off);
      function Over return Boolean is (True);

      generic
         with function "+" (L : Address; R : Storage_Offset) return Address
           is <>;
         with function Op (L : Address; R : Storage_Offset) return Address;
         with function "<" (L, R : T) return Boolean is <>;
      procedure Gen (Kind : Positive);

      procedure Gen (Kind : Positive) is
      begin
         case Kind is
            when 1      => Put (A + Off);
            when 2      => Put (Op (Addr, Off));
            when 3      => Put (X < V);
            when others => Put (System.Storage_Elements."+" (A, Off));
         end case;
      end Gen;

      procedure Gen_1 is new Gen (Op => "-");
      procedure Gen_2 is new Gen ("-", "+");
   begin
      for J in 1 .. 50 loop
         begin
            case J is
               when 1  => Put (A + Off);
               when 2  => Put (Off + A);
               when 3  => Put (A - Off);
               when 4  => Put (Addr + Off);
               when 5  => Put (Addr - 1);
               when 6  => Put (Integer (Addr - A));
               when 7  => Put (Integer (A mod Off));
               when 8  => Put ("+" (A, Off));
               when 9  => Put (System.Storage_Elements."+" (A, Off));
               when 10 => Put ("+" (Right => A, Left => Off));
               when 11 => Put (A + Over);
               when 12 => Put (A + (if J = 12 then Off else 1));
               when 13 => Put (A + (Off + 1));
               when 14 => Put (Add (Addr, Off));
               when 15 => Put (A & Off);
               when 16 => Put (A * Off);
               when 17 => Put ("&" (A, Off));
               when 18 => Put (Addr < A);
               when 19 => Put (A <= Addr);
               when 20 => Put (Integer (X + V));
               when 21 => Put (Integer (V + X));
               when 22 => Put (Integer (-X));
               when 23 => Put (Integer (abs X));
               when 24 => Put (X < V);
               when 25 => Put (V < X);
               when 26 => Put ("<" (X, V));
               when 27 => Put (Less (X, V));
               when 28 => Put (Integer (V * S));
               when 29 => Put (Integer (X * S));
               when 30 => Put (Int (Pr + Val (3)));
               when 31 => Put (Int (-Pr));
               when 32 => Put (Pr > Val (3));
               when 33 => Put (Int ("+" (Pr, Pr)));
               when 34 => Put (Integer (Shift_Left (By, 1)));
               when 35 => Put (Integer (Shift_Left (Unsigned_8'(3), Amt)));
               when 36 => Put (Integer (Shift_Right (By, Amt)));
               when 37 => Put (Integer (Shift_Right_Arithmetic (By, Amt)));
               when 38 => Put (Integer (Rotate_Left (By, Amt)));
               when 39 => Put (Integer (Rotate_Right (By, 1)));
               when 40 => Put (Integer (Shift_Left (Mo, Amt)));
               when 41 => Put (Integer (Rotate_Right (Mo, 1)));
               when 42 => Put (Integer (Shl (By, Amt)));
               when 43 => Put (Integer (To_I8 (By)));
               when 44 => Put (Integer (Integer_8'(not By)));
               when 45 => Gen_1 (1);
               when 46 => Gen_1 (2);
               when 47 => Gen_1 (3);
               when 48 => Gen_1 (4);
               when 49 => Gen_2 (1);
               when 50 => Gen_2 (2);
            end case;

            if J mod 10 = 0 then
               New_Line;
            end if;
         exception
            when Constraint_Error => Raised := Raised + 1;
         end;
      end loop;
   end Run;

begin
   Run (5, To_Address (200), 7, 9, Val (12), 16#91#, 16#8001#, 2);
   Put_Line (Raised'Image);
   Run (null, null, null, null, null, null, null, null);
   Put_Line (Raised'Image);
end Opt_Intrinsic_Ops;

--  TEST: run -gnatX0
--  OUTPUT:  105 105 95 205 199 100 0 105 105 105
--  OUTPUT:  105 105 106 205 105 95 105 F T 57
--  OUTPUT:  57-7 7 T F T T 450 63 15
--  OUTPUT: -12 T 24 34 12 36 228 70 200 4
--  OUTPUT:  49152 68-111-111 105 195 T 105 95 205
--  OUTPUT:  0
--  OUTPUT:  50
