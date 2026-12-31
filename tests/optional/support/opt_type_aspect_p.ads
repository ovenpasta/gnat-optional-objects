--  See opt_type_aspect_units.adb

package Opt_Type_Aspect_P is
   pragma Elaborate_Body;

   type T is null or range 0 .. 100
     with Dynamic_Predicate => Even (Integer (T)),
          Default_Value     => Dflt,
          Predicate_Failure => Msg (Integer (T));
   Dflt : constant := 8;
   function Even (X : Integer) return Boolean;
   function Msg (X : Integer) return String;

   type E is null or (Red, Green, Blue)
     with Static_Predicate => E in Red | Blue, Default_Value => Blue;
   for E use (3, 5, 200);

   package Inner is
      type U is null or mod 16
        with Predicate => U /= 3 and Opt_Type_Aspect_P.Even (Integer (U))
                            and Opt_Type_Aspect_P.Inner.U /= 6;
      type Z is null or range 1 .. 10;
      pragma Predicate (Entity => Z, Check => Z < 7);
      pragma Predicate_Failure (Z, "z bad" & Z'Image);
   end Inner;

   type Priv is private;
   function Make (I : Integer) return Priv;
   function Get (X : Priv) return Integer;

   generic
      type Rng is range <>;
      Lim : Rng;
   package G is
      type T is null or range 0 .. 50
        with Dynamic_Predicate => Rng (T) < Lim, Default_Value => 1;
      type E is null or (Red, Green, Blue)
        with Predicate => E /= Green, Default_Value => Blue;
      for E use (1, 7, 9);
      type D is null or delta 0.5 range 0.0 .. 4.0;
      for D'Small use 0.5;
      pragma Predicate (D, D /= 1.5);
      X : T;
      Y : not null T;
      Z : not null E;
      function F (X : Integer) return T;
      function H (X : Integer) return E;
      function Half (X : Integer) return D;
   end G;

private
   type W is null or range 1 .. 9
     with Predicate => W /= 5, Default_Value => 2;
   type Priv is record
      A : W;
      B : not null W;
   end record;
end Opt_Type_Aspect_P;
