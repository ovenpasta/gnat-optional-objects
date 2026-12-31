package Opt_Inherit_Y.C is
   type Da is new A (1 .. 2);
   type Dv is new V (3);
   procedure Go;
private
   Z : Integer := 1;
end Opt_Inherit_Y.C;
