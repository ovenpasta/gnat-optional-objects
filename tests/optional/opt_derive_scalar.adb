--  Types derived from optional scalar subtypes: the first subtype of D
--  includes null as the parent subtype does (3.4(6.1)); the inherited
--  subprograms have D where the parent type has null or T, and not null D
--  for not null T

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Derive_Scalar_Pkg;

procedure Opt_Derive_Scalar is
   Bad : Natural := 0;
   Tot : Natural := 0;

   procedure Check (Id : Integer; OK : Boolean) is
   begin
      Tot := Tot + 1;

      if not OK then
         Bad := Bad + 1;
         Put_Line ("wrong:" & Id'Image);
      end if;
   end Check;

   package Pk is
      type T is null or range 1 .. 100;
      Last : null or Integer;

      procedure In_Null (X : T);
      procedure In_Value (X : not null T);
      procedure Move (X : in out T; Y : out T);
      function Same (X : T) return T;
      function Same_Value (X : not null T) return not null T;
      function No_T return T;
      function Sixty return T is (60);
      procedure Clear (X : not null access T);
      function "+" (L, R : T) return T;
      function "-" (L, R : not null T) return not null T;
   end Pk;

   package body Pk is
      procedure In_Null (X : T) is
      begin
         Last := Integer (X);
      exception
         when Constraint_Error => Last := null;
      end In_Null;

      procedure In_Value (X : not null T) is
      begin
         Last := Integer (X);
      end In_Value;

      procedure Move (X : in out T; Y : out T) is
      begin
         Y := X;
         X := null;
      end Move;

      function Same (X : T) return T is (X);
      function Same_Value (X : not null T) return not null T is (X);
      function No_T return T is (null);

      procedure Clear (X : not null access T) is
      begin
         X.all := null;
      end Clear;

      function "+" (L, R : T) return T is
        (if L = null then R elsif R = null then L else 77);
      function "-" (L, R : not null T) return not null T is (66);
   end Pk;

   --  Raise Constraint_Error in each of these

   generic
      with procedure Proc;
   procedure Raises (Id : Integer);

   procedure Raises (Id : Integer) is
   begin
      Proc;
      Check (Id, False);
   exception
      when Constraint_Error => Check (Id, True);
   end Raises;

   procedure Inherited is
      type D is new Pk.T;
      X : D;
      Y : D := 4;
      A : aliased D := 5;
      V : not null D := 9;

      procedure R1 is begin In_Value (X); end R1;
      procedure R2 is begin X := Same_Value (X); end R2;
      procedure R3 is begin X := Y - X; end R3;
      procedure R4 is begin V := No_T; end R4;
      procedure C1 is new Raises (R1);
      procedure C2 is new Raises (R2);
      procedure C3 is new Raises (R3);
      procedure C4 is new Raises (R4);
   begin
      Check (1, X = null);
      In_Null (Y);
      Check (2, Pk.Last = 4);
      In_Null (X);
      Check (3, Pk.Last = null);
      In_Null (null);
      Check (4, Pk.Last = null);
      In_Null (6);
      Check (5, Pk.Last = 6);
      In_Value (Y);
      Check (6, Pk.Last = 4);
      Move (Y, X);
      Check (7, X = 4 and then Y = null);
      Check (8, Same (Y) = null and then Same (X) = 4);
      Check (9, No_T = D'(null));
      Clear (A'Access);
      Check (10, A = null);
      Check (11, X + null = 4 and then Y + null = null);
      Check (12, X + X = 77 and then X - V = 66);
      X := null;
      C1 (13);
      C2 (14);
      C3 (15);
      C4 (16);
      Check (17, V = 9);
   end Inherited;

   --  Constraints, and conversions between D, T, null or Integer and the types
   --  of the values

   procedure Converted is
      use type Pk.T;
      type D is new Pk.T range 1 .. 50;
      subtype Opt_Int is null or Integer;
      X  : D := 3;
      Y  : Pk.T;
      I  : Opt_Int;
      V  : not null D := 7;
      N  : Integer := 2;

      procedure R1 is begin X := D (Pk.T'(51)); end R1;
      procedure R2 is begin X := Sixty; end R2;
      procedure R4 is begin N := Integer (D (Y)); end R4;
      procedure C1 is new Raises (R1);
      procedure C2 is new Raises (R2);
      procedure C4 is new Raises (R4);
   begin
      Check (21, D (Y) = null and then Pk.T (X) = 3);
      X := D (Y);
      Check (22, X = null);
      Y := Pk.T (X);
      Check (23, Y = null);
      I := Opt_Int (X);
      Check (24, I = null);
      I := 8;
      X := D (I);
      Check (25, X = 8);
      X := D (N);
      Check (26, X = 2 and then V = 7);
      C1 (27);
      C2 (28);
      C4 (29);
      Check (30, D'Last = 50 and then D'First = 1);
      Check (31, X = 2 and then N = 2);
   end Converted;

   --  Three levels, the parent being a subtype of null or V

   procedure Levels is
      type V is range -9 .. 9;
      subtype S is null or V;
      type D1 is new S range -5 .. 5;
      subtype S1 is D1 range 0 .. 4;
      type D2 is new S1;
      type D3 is new D2 range 1 .. 3;
      X : D3;
      Y : D1 := 0;
      W : S := 5;

      procedure R1 is begin X := D3 (Y); end R1;
      procedure R2 is begin W := S (D2 (W)); end R2;
      procedure C1 is new Raises (R1);
      procedure C2 is new Raises (R2);
   begin
      Check (41, X = null and then D3'Last = 3 and then D2'Last = 4);
      X := 2;
      Check (42, S (X) = 2 and then D1 (X) = 2);
      C1 (43);
      C2 (44);
      Y := null;
      X := D3 (Y);
      Check (45, X = null);
   end Levels;

   --  Attributes, images, membership tests and cases

   procedure Uses is
      type Color is null or (Red, Green, Blue);
      type D is new Color;
      for D use (2, 4, 8);
      type Row is array (1 .. 2) of D;
      X : D;
      R : Row := (2 => Blue, others => <>);

      function Kind (X : D) return Integer is
      begin
         case X is
            when Red    => return 1;
            when others => return 2;
         end case;
      end Kind;

      procedure R1 is begin Check (0, Kind (null) = 0); end R1;
      procedure C1 is new Raises (R1);
   begin
      Check (51, X'Image = "NULL" and then D'Image (Red) = "RED");
      Check (52, D'Value ("NULL") = null and then D'Value ("blue") = Blue);
      Check (53, X in D and then X not in Red | Blue and then X in null | Red);
      Check (54, R (1) = null and then R (2) = Blue);
      X := Green;
      Check (55, D'Succ (X) = Blue and then D'Pos (X) = 1);
      Check (56, D'Enum_Rep (X) = 4);
      Check (57, Color (X) = Green and then D (Color'(Red)) = Red);
      Check (58, Kind (Red) = 1 and then Kind (X) = 2);
      C1 (59);
      R := (others => null);
      Check (60, (for all E of R => E = null));
   end Uses;

   --  Overriding, and operations that differ only by the null inclusion

   package Over is
      type D is new Pk.T;
      overriding procedure In_Null (X : D);
      procedure In_Value (X : D);
      Count : Natural := 0;
      type E is new D;
   end Over;

   package body Over is
      procedure In_Null (X : D) is begin Count := Count + 1; end In_Null;
      procedure In_Value (X : D) is begin Count := Count + 10; end In_Value;
   end Over;

   --  In a generic unit, for a parent outside or a formal type

   generic
      type F is private;
      No_F : F;
   package Gen is
      type D is new Pk.T range 1 .. 9;
      type DF is new F;
      X : D;
      Y : DF;
      function Test return Boolean;
   end Gen;

   package body Gen is
      type Local is new D;
      L : Local;
      function Test return Boolean is
        (X = null and then L = null and then Same (X) = null
          and then F (Y) = No_F);
   end Gen;

   package Inst is new Gen (Pk.T, null);

   procedure R1 is begin Inst.X := Inst.D (Pk.T'(10)); end R1;
   procedure C1 is new Raises (R1);

begin
   Inherited;
   Converted;
   Levels;
   Uses;

   declare
      X : Over.D;
      Y : Over.E := 3;
   begin
      Over.In_Null (X);
      Over.In_Value (X);
      Over.In_Value (Over.D'(null));
      Over.In_Null (Y);
      Over.In_Value (Y);
      Check (71, Over.Count = 32);
   end;

   Check (72, Inst.Test);
   C1 (73);

   Opt_Derive_Scalar_Pkg.Test (Bad);
   Put_Line (Bad'Image & " of" & Tot'Image);
end Opt_Derive_Scalar;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_derive_scalar_pkg.ads support/opt_derive_scalar_pkg.adb
--  OUTPUT:  0 of 46
