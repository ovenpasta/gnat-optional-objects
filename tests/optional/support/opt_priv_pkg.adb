package body Opt_Priv_Pkg is
   function Make (I : Integer) return T is
   begin
      return R : T do
         R.V.Id := I;
         R.K := 100 + I;
      end return;
   end Make;
   function Val (X : T) return Integer is (X.V.Id);
   function "=" (L, R : T) return Boolean is (L.V.Id = R.V.Id);
   procedure Adjust (X : in out C) is
   begin
      Live := Live + 1; Copies := Copies + 1;
   end Adjust;
   procedure Finalize (X : in out C) is
   begin
      if X.Id /= -1 then Live := Live - 1; X.Id := -1; end if;
   end Finalize;
   procedure Initialize (X : in out C) is
   begin
      Live := Live + 1;
   end Initialize;
end Opt_Priv_Pkg;
