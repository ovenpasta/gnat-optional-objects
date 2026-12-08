function Opt_Xu_Upper (S : null or String) return null or String is
begin
   if S = null then
      return null;
   end if;

   declare
      R : String := S;
   begin
      for C of R loop
         if C in 'a' .. 'z' then
            C := Character'Val (Character'Pos (C) - 32);
         end if;
      end loop;
      return R;
   end;
end Opt_Xu_Upper;
