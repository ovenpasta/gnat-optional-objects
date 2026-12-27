separate (Opt_Rpl)
function Sum_U (X : U) return Integer is
   R : Integer := X.K;
   L : constant null or U := X.L;
begin
   if L /= null then
      R := R + Sum (U'(L));
   end if;

   if X.M /= null then
      R := R + Sum (X.M);
   end if;

   return R;
end Sum_U;
