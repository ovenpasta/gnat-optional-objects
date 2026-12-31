--  Private and incomplete types whose completion is a scalar type that
--  includes null, used before the completion

package Opt_Private_Scalar_Pkg is
   type P is private;
   type E is private;
   type D is private;
   type L is limited private;
   No_P : constant P;
   P4   : constant P;

   type Acc is access P;
   type Rec is record
      C : P;
      N : Integer := 0;
   end record;
   type Arr is array (Positive range <>) of P;

   function  To_P (I : Integer) return P;
   function  To_E (I : Integer) return E;
   function  To_D (I : Integer) return D;
   procedure Clear (X : in out P);
   procedure Clear (X : in out E);
   procedure Clear (X : in out D);
   procedure Set (X : in out L; I : Integer);
   function  Is_Set (X : L) return Boolean;
   function  Same (X, Y : P := No_P) return Boolean;
   procedure Swap (X, Y : in out P);

   type I;
   type Acc_I is access I;
   type I is null or range 1 .. 9;

   type T is null or range 0 .. 100;
   procedure Show (X : T; Null_Seen : in out Boolean);

private
   type P is null or range 1 .. 9;
   No_P : constant P := null;
   P4   : constant P := 4;

   type E is null or (E1, E2, E3);
   type D is new T range 1 .. 50;
   type L is null or digits 6;
end Opt_Private_Scalar_Pkg;
