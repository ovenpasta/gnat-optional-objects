--  "not null S", S being a subtype that includes null of a scalar type: its
--  values are those of S except null, in all the supported positions

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Not_Null_Basic is
   type Phone is range 0 .. 9_999;
   type Color is (Red, Green, Blue);
   type Money is delta 0.01 digits 8;
   subtype Opt_Phone is null or Phone;
   subtype Same_Phone is Opt_Phone;
   subtype Req_Phone is not null Opt_Phone;
   subtype Req_Same is not null Same_Phone;
   subtype Opt_Again is null or Req_Phone;
   subtype Opt_Int is null or Integer;
   subtype Opt_Nat is null or Natural;
   subtype Opt_Color is null or Color;
   subtype Opt_Real is null or Float;
   subtype Opt_Money is null or Money;
   subtype Opt_Bool is null or Boolean;
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;
   subtype Opt_Even is null or Even;

   type Rec is record
      A : not null Opt_Nat := 1;
      B : not null Opt_Color := Green;
      C : not null Opt_Int range 1 .. 10 := 2;
      D : Opt_Nat;
   end record;
   type Vec is array (1 .. 3) of not null Opt_Nat;
   type Vec_10 is array (Positive range <>) of not null Opt_Int range 1 .. 10;
   type Der is new not null Opt_Int;
   type Der_10 is new not null Opt_Nat range 0 .. 10;
   type Fun is access function (X : not null Opt_Nat) return not null Opt_Nat;

   Nul : Opt_Int;
   Neg : Opt_Int := -5;
   Pos : Opt_Int := 5;
   Fifty : Opt_Int := 50;

   procedure Check (S : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAIL " & S);
      end if;
   end Check;

   generic
      with procedure T;
   procedure Try (S : String; Raises : Boolean);
   procedure Try (S : String; Raises : Boolean) is
   begin
      T;
      if Raises then
         Put_Line ("FAIL no exception " & S);
      end if;
   exception
      when Constraint_Error =>
         if not Raises then
            Put_Line ("FAIL exception " & S);
         end if;
   end Try;

   --  Profiles: the declaration and the body need not use the same name

   procedure Dial (X : not null Opt_Phone);
   procedure Dial (X : Phone) is
   begin
      Put_Line ("Dial" & X'Image);
   end Dial;
   function Next (X : Natural) return Natural;
   function Next (X : not null Opt_Nat) return not null Opt_Nat is (X + 1);
   function Value (X : Opt_Int) return not null Opt_Nat is (X);
   function Value_R (X : Opt_Int) return not null Opt_Nat is
   begin
      return R : not null Opt_Nat := X do
         R := R + 1;
      end return;
   end Value_R;
   procedure Bump (X : in out not null Opt_Int) is begin X := X + 1; end Bump;
   procedure Clear (X : out not null Opt_Int) is begin X := 0; end Clear;
   function Ren (X : not null Opt_Nat) return not null Opt_Nat renames Next;
   F : constant Fun := Next'Access;

   package Def is
      C : constant not null Opt_Int;
      D : constant Integer;
      E : constant not null Opt_Int;
   private
      C : constant Integer := 11;
      D : constant not null Opt_Int := 12;
      E : constant not null Opt_Int := 13;
   end Def;

   protected Prot is
      procedure Set (X : not null Opt_Nat);
      function Get return not null Opt_Nat;
   private
      V : not null Opt_Nat := 3;
   end Prot;
   protected body Prot is
      procedure Set (X : not null Opt_Nat) is begin V := X; end Set;
      function Get return not null Opt_Nat is (V);
   end Prot;

   task Server is
      entry Swap (X : in out not null Opt_Nat; Y : not null Opt_Color);
   end Server;
   task body Server is
   begin
      loop
         begin
            select
               accept Swap (X : in out not null Opt_Nat;
                            Y : not null Opt_Color)
               do
                  X := X + Color'Pos (Y);
               end Swap;
            or
               terminate;
            end select;
         end;
      end loop;
   end Server;

   W  : not null Opt_Nat := 7;
   P  : Req_Phone := 12;
   Q  : Phone := P;
   Q2 : Req_Same := Q;
   O  : Opt_Again := P;
   K  : constant not null Opt_Color := Blue;
   R  : not null Opt_Real range 0.0 .. 1.0 := 0.5;
   M  : not null Opt_Money := 1.25;
   B  : aliased not null Opt_Bool := True;
   Bp : constant access Boolean := B'Access;
   Rc : Rec;
   V  : Vec := (1, 2, 3);
   V1 : Vec_10 (1 .. 2) := (1, 2);
   Dr : Der := 4;
   Dt : Der_10 := 4;

   procedure T1 is begin W := Nul; end T1;
   procedure T2 is begin W := Neg; end T2;
   procedure T3 is begin W := Pos; end T3;
   procedure T4 is X : not null Opt_Int := Nul; begin Clear (X); end T4;
   procedure T5 is begin Rc.A := Nul; end T5;
   procedure T6 is begin Rc.C := Fifty; end T6;
   procedure T7 is begin V (2) := Nul; end T7;
   procedure T8 is begin V := (1, Neg, 3); end T8;
   procedure T9 is begin V1 (1) := Fifty; end T9;
   procedure T10 is begin W := Next (Nul); end T10;
   procedure T11 is begin W := Next (Neg); end T11;
   procedure T12 is begin W := Value (Nul); end T12;
   procedure T13 is begin W := Value (Neg); end T13;
   procedure T14 is begin W := Value_R (Nul); end T14;
   procedure T15 is begin Bump (Nul); end T15;
   procedure T16 is begin Clear (Pos); end T16;
   procedure T19 is begin W := F (Nul); end T19;
   procedure T20 is begin Prot.Set (Nul); end T20;
   procedure T21 is begin Server.Swap (W, K); end T21;
   procedure T22 is
      X : not null Opt_Int range 1 .. 10 := Fifty;
   begin
      null;
   end T22;
   procedure T23 is
      X : Der_10 := Der_10 (Integer'(Fifty));
   begin
      null;
   end T23;
   procedure T24 is
      X : constant Rec := (A => Nul, others => <>);
   begin
      null;
   end T24;
   procedure T25 is
      subtype Bad is not null Opt_Nat range -1 .. 5;
      X : Bad;
   begin
      X := 1;
   end T25;
   procedure X1 is new Try (T1);
   procedure X2 is new Try (T2);
   procedure X3 is new Try (T3);
   procedure X4 is new Try (T4);
   procedure X5 is new Try (T5);
   procedure X6 is new Try (T6);
   procedure X7 is new Try (T7);
   procedure X8 is new Try (T8);
   procedure X9 is new Try (T9);
   procedure X10 is new Try (T10);
   procedure X11 is new Try (T11);
   procedure X12 is new Try (T12);
   procedure X13 is new Try (T13);
   procedure X14 is new Try (T14);
   procedure X15 is new Try (T15);
   procedure X16 is new Try (T16);
   procedure X19 is new Try (T19);
   procedure X20 is new Try (T20);
   procedure X21 is new Try (T21);
   procedure X22 is new Try (T22);
   procedure X23 is new Try (T23);
   procedure X24 is new Try (T24);
   procedure X25 is new Try (T25);

begin
   Dial (Opt_Phone (Q));
   Dial (12);
   Check ("init", W = 7 and then Q2 = 12 and then O = 12 and then K = Blue);
   Check ("init 2", R = 0.5 and then M = 1.25 and then Bp.all);
   Check ("rec", Rc.A = 1 and then Rc.B = Green and then Rc.C = 2
                 and then Rc.D = null);
   Check ("der", Dr + 1 = 5 and then Dt + 1 = 5 and then V1 (2) = 2);
   Check ("def", Def.C = 11 and then Def.D = 12 and then Def.E = 13);
   X1 ("1", True);
   X2 ("2", True);
   X3 ("3", False);
   X4 ("4", True);
   X5 ("5", True);
   X6 ("6", True);
   X7 ("7", True);
   X8 ("8", True);
   X9 ("9", True);
   X10 ("10", True);
   X11 ("11", True);
   X12 ("12", True);
   X13 ("13", True);
   X14 ("14", True);
   X15 ("15", True);
   X16 ("16", False);
   X19 ("19", True);
   X20 ("20", True);
   X21 ("21", False);
   X22 ("22", True);
   X23 ("23", True);
   X24 ("24", True);
   X25 ("25", True);
   Check ("W", W = 7);
   Check ("V", V = (1, 2, 3) and then V1 (1) = 1);
   Check ("clear", Pos = 0);
   Pos := 5;
   Prot.Set (Pos);
   Check ("prot", Prot.Get = 5);
   Bump (Pos);
   Check ("bump", Pos = 6 and then Value_R (Pos) = 7 and then Ren (3) = 4);

   --  The predicate of S

   begin
      declare
         E : not null Opt_Even := Pos;
      begin
         Check ("even", E = 6);
         E := Neg;
         Put_Line ("FAIL predicate");
      end;
   exception
      when others => Put_Line ("predicate");
   end;

   Put_Line ("done");
end Opt_Not_Null_Basic;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: Dial 12
--  OUTPUT: Dial 12
--  OUTPUT: predicate
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: Dial 12
--  OUTPUT: Dial 12
--  OUTPUT: predicate
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -gnatVa
--  OUTPUT: Dial 12
--  OUTPUT: Dial 12
--  OUTPUT: predicate
--  OUTPUT: done
