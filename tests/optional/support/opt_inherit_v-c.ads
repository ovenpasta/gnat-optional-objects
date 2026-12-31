package Opt_Inherit_V.C is
   type D is new R;
   procedure Go;
private
   type E is new R;
   type F is new D;
end Opt_Inherit_V.C;
