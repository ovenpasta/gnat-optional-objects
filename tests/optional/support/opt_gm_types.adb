package body Opt_Gm_Types is
   function Make (I : Integer) return Secret is ((I => I, Pad => I * 7));
   function Img (S : Secret) return String is ("#" & S.I'Image);
   function "=" (L, R : Secret) return Boolean is (L.I mod 10 = R.I mod 10);
end Opt_Gm_Types;
