--  Used by opt_derive_scalar: derived types in the visible and private parts

package Opt_Derive_Scalar_Pkg is
   type T is null or range 0 .. 1000;
   function Twice (X : T) return T is
     (if X = null then null else X * 2);

   type D is new T range 0 .. 500;
   No_D : constant D := null;

   type Rec is private;
   function Is_Empty (R : Rec) return Boolean;
   function Make (X : D) return Rec;

   procedure Test (Bad : in out Natural);

private
   type Hidden is new D range 0 .. 100;
   type Rec is record
      H : Hidden;
   end record;

   function Is_Empty (R : Rec) return Boolean is (R.H = null);
   function Make (X : D) return Rec is ((H => Hidden (X)));
end Opt_Derive_Scalar_Pkg;
