--  See opt_eq_use.adb and opt_eq_use_reject.adb

package Opt_Eq_Use_P is
   type T is range 1 .. 100;
   type R is record
      A : Integer := 5;
   end record;
   type Other is record
      A : Integer := 5;
   end record;

   VT : T := 5;
   VR : R;
   OT : null or T;
   OR1 : null or R;

   --  The optional results are null, the other values are 5

   function F return T;
   function F return null or T;
   function G return R;
   function G return null or R;
   function K return Other;
   function K return null or T;
   function J return Integer;
   function J return null or T;

   --  Each call of these functions returns another value of T or R, so that
   --  N = N is False for T and True for null or T

   function N return T;
   function N return null or T;
   function M return R;
   function M return null or R;
end Opt_Eq_Use_P;
