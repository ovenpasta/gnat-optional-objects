--  Actual types of opt_gm_main.adb, declared in their own unit

with Opt_Ctl;

package Opt_Gm_Types is
   type Pair is record
      A, B : Integer;
      C    : Opt_Ctl.C;
   end record;

   function Img (P : Pair) return String is
     ("(" & P.A'Image & "," & P.B'Image & ")");

   type Secret is private;
   function Make (I : Integer) return Secret;
   function Img (S : Secret) return String;
   function "=" (L, R : Secret) return Boolean;
private
   type Secret is record
      I   : Integer;
      Pad : Integer;
   end record;
end Opt_Gm_Types;
