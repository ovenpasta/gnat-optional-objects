package body Opt_Type_Units_G is
   type Loc is null or range 1 .. 3;
   L : Loc;
   procedure Bump (X : in out Score) is
      type Inner is null or (A, B);
      I : Inner := B;
      V : null or Pos := X;
   begin
      if L = null and then I = B and then P = 1 and then V = X then
         X := Score (Pos (X) + Pos (Lim));
         L := 2;
      else
         X := null;
      end if;
   end Bump;
end Opt_Type_Units_G;
