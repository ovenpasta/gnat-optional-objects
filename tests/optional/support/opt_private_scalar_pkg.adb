package body Opt_Private_Scalar_Pkg is
   function To_P (I : Integer) return P is (P (I));
   function To_E (I : Integer) return E is (E'Val (I - 1));
   function To_D (I : Integer) return D is (D (I));

   procedure Clear (X : in out P) is
   begin
      X := null;
   end Clear;

   procedure Clear (X : in out E) is
   begin
      X := null;
   end Clear;

   --  The operation inherited from T is that of the full view

   procedure Clear (X : in out D) is
      Seen : Boolean := False;
   begin
      X := null;
      Show (X, Seen);

      if not Seen then
         raise Program_Error;
      end if;
   end Clear;

   procedure Set (X : in out L; I : Integer) is
   begin
      X := (if I = 0 then null else L (I));
   end Set;

   function Is_Set (X : L) return Boolean is (X /= null);

   function Same (X, Y : P := No_P) return Boolean is (X = Y);

   procedure Swap (X, Y : in out P) is
      Old : constant P := X;
   begin
      X := Y;
      Y := Old;
   end Swap;

   procedure Show (X : T; Null_Seen : in out Boolean) is
   begin
      Null_Seen := X = null;
   end Show;
end Opt_Private_Scalar_Pkg;
