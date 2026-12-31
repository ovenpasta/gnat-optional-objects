package body Opt_Wp_C is
   package body G is
      function Two return Boolean is
         X : null or T;
      begin
         X := T'(A => 2);
         return X.A = 2;
      end Two;
   end G;
   Y : null or T;
   function Three return Boolean is
   begin
      Y := T'(A => 3);
      return I.Check and then Y = T'(A => 3);
   end Three;
end Opt_Wp_C;
