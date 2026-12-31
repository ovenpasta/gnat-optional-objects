package body Opt_Grc_Q is
   type C is (A, B, D);
   type R is record I : Integer; end record;

   generic
   package L is
      VC : null or C;
      VR : null or R;
   end L;

   for C use (A => 1, B => 5, D => 9);
   for R'Size use 64;

   package body G is
      package I is new L;
      XC : null or C;
      XR : null or R;

      function Check return Boolean is
      begin
         I.VC := B;
         I.VR := R'(I => 3);
         XC := I.VC;
         XR := I.VR;
         return XC = B and then XR = I.VR and then XR = R'(I => 3);
      end Check;
   end G;
end Opt_Grc_Q;
