package Opt_Inherit_W.C is
   type D is new R;
   type U is new S range 1 .. 5;
   type U2 is new S;
   procedure Go;
private
   procedure Hs (X : null or U2);
   X : null or U := Hf (3);
end Opt_Inherit_W.C;
