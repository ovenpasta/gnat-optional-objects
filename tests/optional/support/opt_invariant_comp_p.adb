package body Opt_Invariant_Comp_P is

   function Ok (X : D) return Boolean is
   begin
      Checks := Checks + 1;
      return X.A > 0;
   end Ok;

   function Ok_Both (X : Both) return Boolean is (X.C.A = 1);

   function New_Pair return Pair is
      X : Pair;
   begin
      return X;
   end New_Pair;

   procedure Set (X : in out Rec; I : Integer) is
   begin
      X.B := D'(A => I);
   end Set;

   procedure Set (X : in out Arr; I : Integer) is
   begin
      X.A (3) := D'(A => I);
   end Set;

   procedure Set (X : in out Matrix; I : Integer) is
   begin
      X.M (2, 1).A (2) := D'(A => I);
   end Set;

   procedure Set (X : in out Nested; I : Integer) is
   begin
      X.S.Q := D'(A => I);
   end Set;

   procedure Set (X : in out Variant; I : Integer) is
   begin
      X := (K => 2, F => D'(A => 1), C => (A => 1), G => D'(A => I));
   end Set;

   procedure Set (X : in out Root; I : Integer) is
   begin
      X.B := D'(A => I);
   end Set;

   procedure Set_Ext (X : in out Ext; I : Integer) is
   begin
      X.C := D'(A => I);
   end Set_Ext;

   overriding procedure Set (X : in out Derived; I : Integer) is
   begin
      X.B := D'(A => I);
   end Set;

   procedure Set (X : in out Both; I : Integer) is
   begin
      X.A (2) := D'(A => I);
   end Set;

end Opt_Invariant_Comp_P;
