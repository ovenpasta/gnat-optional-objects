package body Opt_Invariant_Comp_Q is

   function Ok (X : D) return Boolean is
   begin
      Checks := Checks + 1;
      return X.A > 0;
   end Ok;

   procedure Set (X : in out Tree; I : Integer) is
      Child : constant Tree := (V => (A => I), K => (null, null));
   begin
      X := (V => (A => 1), K => (Child, null));
      Checks := 0;
   end Set;

   procedure Set (X : in out Pair_Tree; I : Integer) is
      Child : constant Pair_Tree := (V => (A => I), K => (null, null));
   begin
      X := (V => (A => 1), K => (null, Child));
      Checks := 0;
   end Set;

   procedure Set (X : in out Opt_Tree; I : Integer) is
      Child : constant Opt_Tree := (V => D'(A => I), K => (null, null));
   begin
      X := (V => D'(A => 1), K => (Child, null));
      Checks := 0;
   end Set;

   procedure Set (X : in out Inner; I : Integer) is
   begin
      X := (V => (W => (A => 1)), P => D'(A => I));
      Checks := 0;
   end Set;

   procedure Set (X : in out Outer; I : Integer) is
   begin
      X.C := Inner'(V => (W => (A => 1)), P => D'(A => I));
      Checks := 0;
   end Set;

   procedure Set (X : in out Outer_Array; I : Integer) is
      Good, Bad : Outer;
   begin
      Good.C := Inner'(V => (W => (A => 1)), P => null);
      Bad.C := Inner'(V => (W => (A => 1)), P => D'(A => I));
      X := (Good, Bad);
      Checks := 0;
   end Set;

end Opt_Invariant_Comp_Q;
