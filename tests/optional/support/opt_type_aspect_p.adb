--  See opt_type_aspect_units.adb

package body Opt_Type_Aspect_P is
   function Even (X : Integer) return Boolean is (X mod 2 = 0);
   function Msg (X : Integer) return String is ("odd" & X'Image);

   function Make (I : Integer) return Priv is (A => W (I), others => <>);
   function Get (X : Priv) return Integer is
     (Integer (X.B) + (if X.A = null then 100 else Integer (X.A)));

   package body G is
      type L is null or range 0 .. 99 with Predicate => L /= 5;
      function F (X : Integer) return T is (T (L (X)));
      function H (X : Integer) return E is (E'Val (X));
      function Half (X : Integer) return D is (D (Float (X) / 2.0));
   end G;
end Opt_Type_Aspect_P;
