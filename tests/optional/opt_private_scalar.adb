--  A private type completed by a scalar type that includes null: outside of
--  the package, it is an ordinary private type. Its equality is that of the
--  optional type (two nulls are equal, whatever value they had before), also
--  for components, in instances and for types derived from it.

with Ada.Containers.Vectors;
with Ada.Text_IO;            use Ada.Text_IO;
with Opt_Private_Scalar_Pkg; use Opt_Private_Scalar_Pkg;
with Opt_Private_Scalar_Pkg.Child;

procedure Opt_Private_Scalar is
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

   --  Contexts in which T is private

   generic
      type T is private;
      with function Make (I : Integer) return T;
      with procedure Clear (X : in out T);
   procedure Try (Id : Integer);

   procedure Try (Id : Integer) is
      type R is record
         A : T;
         B : Boolean := True;
      end record;
      type RR is record
         A : R;
      end record;
      type V (K : Boolean := True) is record
         case K is
            when True  => A : T;
            when False => null;
         end case;
      end record;
      type G is tagged record
         A : T;
      end record;
      type G2 is new G with record
         B : T;
      end record;
      type A is array (1 .. 2) of T;
      type Pk is array (1 .. 3) of T with Pack;
      package Vec is new Ada.Containers.Vectors (Positive, T);
      use type Vec.Vector;

      X, Y   : T;
      Z      : T with Volatile;
      R1, R2 : RR;
      V1, V2 : V;
      T1, T2 : G2;
      A1, A2 : A;
      P1, P2 : Pk;
      W1, W2 : Vec.Vector;
   begin
      Check (Id + 1, X = Y and then R1 = R2 and then A1 = A2);
      Check (Id + 2, X'Image = "NULL" and then X'Valid_Scalars);

      X := Make (1);
      Y := Make (2);
      Z := Make (1);
      R1.A.A := X;
      R2.A.A := Y;
      V1 := (True, X);
      V2 := (True, Y);
      T1 := (X, X);
      T2 := (X, Y);
      A1 := (X, Y);
      A2 := (Y, Y);
      P1 := (others => X);
      P2 := (X, X, Y);
      W1.Append (X);
      W2.Append (Y);
      Check (Id + 3, X /= Y and then X = Z and then X = Make (1));
      Check (Id + 4, R1 /= R2 and then V1 /= V2 and then T1 /= T2);
      Check (Id + 5, A1 /= A2 and then P1 /= P2 and then W1 /= W2);
      Check (Id + 6, X in Z | Y and then X not in Y);

      Clear (X);
      Check (Id + 7, X /= Y and then X /= Z);
      Clear (Y);
      Clear (R1.A.A);
      Clear (R2.A.A);
      Clear (V1.A);
      Clear (V2.A);
      Clear (T1.B);
      Clear (T2.B);
      Clear (A1 (1));
      Clear (A2 (1));
      Clear (P1 (3));
      Clear (P2 (3));
      W1 (1) := X;
      W2 (1) := Y;
      Check (Id + 8, X = Y);
      Check (Id + 9, R1 = R2 and then V1 = V2 and then T1 = T2);
      Check (Id + 10, A1 = A2 and then P1 = P2 and then W1 = W2);
      Check (Id + 11, W1.Find_Index (Y) = 1 and then X in Z | Y);
      Check (Id + 12, X'Image = "NULL" and then R1.A.A'Image = "NULL");
   end Try;

   --  Types derived outside of the package, where the parent is private

   type D1 is new P;
   type D2 is new D1;

   function Make (I : Integer) return D1 is (D1 (P'(To_P (I))));
   function Make (I : Integer) return D2 is (D2 (P'(To_P (I))));

   procedure Try_P  is new Try (P, To_P, Clear);
   procedure Try_E  is new Try (E, To_E, Clear);
   procedure Try_D  is new Try (D, To_D, Clear);
   procedure Try_D1 is new Try (D1, Make, Clear);
   procedure Try_D2 is new Try (D2, Make, Clear);

   --  A private type completed by a type derived from the private type

   package Inner is
      type Q is private;
      function  Make (I : Integer) return Q;
      procedure Clear (X : in out Q);
   private
      type Q is new P;
   end Inner;

   package body Inner is
      function Make (I : Integer) return Q is (Q (P'(To_P (I))));

      procedure Clear (X : in out Q) is
      begin
         Clear (P (X));
      end Clear;
   end Inner;

   procedure Try_Q is new Try (Inner.Q, Inner.Make, Inner.Clear);

   X, Y : P;
   LX   : L;
   RP   : Rec := (P4, 1);
   A    : constant Acc := new P;
   AP   : constant Arr := (P4, No_P);
   IX   : constant Acc_I := new I;
   IY   : constant Acc_I := new I'(3);
begin
   Try_P (100);
   Try_E (200);
   Try_D (300);
   Try_D1 (400);
   Try_D2 (500);
   Try_Q (600);

   Check (1, X = No_P and then P4 = To_P (4) and then P4 /= No_P);
   Check (2, Opt_Private_Scalar_Pkg.Same and then Same (X));
   Check (7, not Same (P4));
   Swap (X, RP.C);
   Check (3, X = P4 and then RP = (Y, 1) and then A.all = Y);
   Check (4, AP'Image = "" & ASCII.LF & "[ 4," & ASCII.LF & " NULL]"
             or else AP = (X, Y));
   Check (5, not Is_Set (LX));
   Set (LX, 3);
   Check (6, Is_Set (LX));

   Check (11, IX.all = null and then IY.all = 3);
   IX.all := IY.all;
   IY.all := null;
   Check (12, IX.all + 1 = 4 and then IY.all = null);

   Check (21, Opt_Private_Scalar_Pkg.Child.Test);

   Put_Line (Bad'Image & " of" & Tot'Image);
end Opt_Private_Scalar;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  0 of 82
--  WITH: support/opt_private_scalar_pkg.ads support/opt_private_scalar_pkg.adb
--  WITH: support/opt_private_scalar_pkg-child.ads
--  WITH: support/opt_private_scalar_pkg-child.adb
--  WITH: support/opt_private_scalar_pkg-child-test.adb
--  TEST: run -gnatX0 -gnata -gnatVa -O2 -gnatn
--  OUTPUT:  0 of 82
--  WITH: support/opt_private_scalar_pkg.ads support/opt_private_scalar_pkg.adb
--  WITH: support/opt_private_scalar_pkg-child.ads
--  WITH: support/opt_private_scalar_pkg-child.adb
--  WITH: support/opt_private_scalar_pkg-child-test.adb
