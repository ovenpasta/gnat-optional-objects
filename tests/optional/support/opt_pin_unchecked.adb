package body Opt_Pin_Unchecked is
   pragma Suppress (Interference_Check);

   procedure Insert (T : in out null or Tree; D : Integer) is
   begin
      if T = null then
         T := (Data => D, others => <>);
      elsif D < T.Data then
         Insert (T.Left, D);
      else
         Insert (T.Right, D);
      end if;
   end Insert;

   function Sum (T : null or Tree) return Integer is
     (if T = null then 0 else T.Data + Sum (T.Left) + Sum (T.Right));
end Opt_Pin_Unchecked;
