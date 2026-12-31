package body Opt_Invariant_Freeze_P is

   protected body Prot is
      procedure Clear is
      begin
         Data.C := null;
      end Clear;
   end Prot;

   procedure Set (X : in out Rec; I : Integer) is
      Y : Visible.T;
   begin
      Strict := False;
      Y.Set (I);
      X.C := Y;
      Object := X;
      Strict := True;
      Checks := 0;
   end Set;

   procedure Set (X : in out Arr; I : Integer) is
      Y : Extension.T;
   begin
      Strict := False;
      Y.Set (I);
      X (1) := Y;
      Strict := True;
      Checks := 0;
   end Set;

   procedure Set (X : in out Prot_Rec; I : Integer) is
      Y : Extension.T;
   begin
      Strict := False;
      Y.Set (I);
      X.C := Y;
      Prot.Clear;
      Strict := True;
      Checks := 0;
   end Set;

end Opt_Invariant_Freeze_P;
