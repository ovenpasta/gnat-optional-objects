--  Recursive private types of a library-level package, for opt_rec_private_lib

package Opt_Rpl is
   type T is private;
   type U is tagged private;
   type R is private;

   Two : constant T;

   function Next (X : T) return null or T;
   --  A null inclusion of T before its full view; none for U and R

   function Mk (K : Integer; N : null or T := null) return T;
   function Sum (X : T) return Integer;

   function Mk (K : Integer; N : T) return U;
   function Sum (X : U) return Integer;

   function Mk (K : Integer) return R;
   function Push (X : R; K : Integer) return R;
   function Sum (X : R) return Integer;

   function Report (X : T) return Integer;

   package Nested is
      type V is private;
      function Push (X : V; Y : T) return V;
      function Sum (X : V) return Integer;
   private
      type V is record
         A : null or T;
         B : null or V;
      end record;
   end Nested;

private
   type T is record
      K : Integer := 1;
      L : null or T;
      M : null or U;
   end record;

   type U is tagged record
      K : Integer := 1;
      L : null or U;
      M : null or T;
   end record;

   type R is record
      K : Integer := 1;
      L : null or R;
   end record;

   Two : constant T := (1, T'(1, null, null), null);
end Opt_Rpl;
