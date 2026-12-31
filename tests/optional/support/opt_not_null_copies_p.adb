package body Opt_Not_Null_Copies_P is
   procedure Set (S : in out Shape; X : Integer) is
   begin
      W := X;
   end Set;
   function Get (S : Shape; X : not null Opt_Int) return not null Opt_Int is
     (X);
   overriding function Get (S : Child; X : not null Opt_Int)
     return not null Opt_Int is (X + 1);
   function Inl (X : not null Opt_Int; Y : Dyn) return not null Opt_Int is
      Z : not null Opt_Int range 1 .. 100 := X;
      T : Opt_Int range 1 .. 20 := Y;
   begin
      return (if T = null then Z else Z + Integer (T));
   end Inl;
   procedure Sep (X : not null Opt_Int; R : out not null Opt_Int) is separate;
end Opt_Not_Null_Copies_P;
