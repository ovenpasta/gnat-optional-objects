package body Opt_Type_Decl_P is
   type Loc is null or (Red, Green);
   L : Loc := Green;
   procedure Set (X : in out Rating; Y : out Color; V : Rating) is
   begin
      if X = null then X := V; else X := null; end if;
      Y := Mid;
      if L /= Green or else H /= 3 then
         raise Program_Error;
      end if;
      L := null; L := Green;
   end Set;
end Opt_Type_Decl_P;
