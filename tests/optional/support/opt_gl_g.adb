package body Opt_Gl_G is

   procedure Swap (N : in out null or Integer) is
   begin
      if N = null then
         N := 1;
      else
         N := null;
      end if;
   end Swap;

   function Same_C (C : null or Num) return null or Num is (C);

   function Same_P (P : null or Point) return null or Point is (P);

end Opt_Gl_G;
