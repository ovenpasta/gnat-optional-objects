package body Opt_Inherit_Y.C is
   procedure Go is
      subtype Oa is null or Da;
      subtype Ov is null or Dv;
   begin
      H (Oa'(null)); H (Ov'(null)); Z := Z + 1;
   end Go;
end Opt_Inherit_Y.C;
