package body Opt_Pin_Inline_P is
   function Kill return Integer is
   begin
      X := null;
      declare
         Junk : null or Rec := (F => 77, A => (others => 77), S => (others => 'j'));
      begin
         return 0;
      end;
   end Kill;

   procedure Clobber (V : in out Rec) is
   begin
      X := null;
      V.A := (others => 99);
   end Clobber;

   procedure Clobber2 (V : in out Rec) is
   begin
      X := null;
      V.A := (others => 98);
   end Clobber2;

   function Upper_After_Kill (S : String) return String is
      K : constant Integer := Kill;
   begin
      return S (S'First .. S'First + K + 1);
   end Upper_After_Kill;
end Opt_Pin_Inline_P;
