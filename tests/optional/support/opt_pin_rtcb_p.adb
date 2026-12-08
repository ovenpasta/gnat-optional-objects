package body Opt_Pin_Rtcb_P is
   procedure Release is
   begin
      if Kill then
         Kill := False;
         X := null;
         declare
            Junk : null or Rec := (S  => (others => 'z'),
                                   W  => (others => 'z'),
                                   U  => To_Unbounded_String ((1 .. 64 => 'z')),
                                   BS => B64.To_Bounded_String ((1 .. 64 => 'z')),
                                   A  => (others => 0));
         begin
            null;
         end;
      end if;
   end Release;

   function Map (C : Character) return Character is
   begin
      Release;
      return C;
   end Map;

   function Wide_Map (C : Wide_Character) return Wide_Character is
   begin
      Release;
      return C;
   end Wide_Map;

   function Less (L, R : Integer) return Boolean is
   begin
      Release;
      return L < R;
   end Less;
end Opt_Pin_Rtcb_P;
