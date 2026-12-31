package body Opt_Eq_Use_P is
   function F return T is (5);
   function F return null or T is (null);
   function G return R is ((A => 5));
   function G return null or R is (null);
   function K return Other is ((A => 5));
   function K return null or T is (null);
   function J return Integer is (5);
   function J return null or T is (null);

   Count : Integer := 0;

   function N return T is
   begin
      Count := Count + 1;
      return T (Count);
   end N;

   function N return null or T is (null);

   function M return R is
   begin
      Count := Count + 1;
      return (A => Count);
   end M;

   function M return null or R is (null);
end Opt_Eq_Use_P;
