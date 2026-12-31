package Opt_Inherit_Z is
   package P is
      type I is range 1 .. 100;
      procedure Show (X : null or I) is null;
   end P;
   type T is private;
private
   type T is new P.I;
end Opt_Inherit_Z;
