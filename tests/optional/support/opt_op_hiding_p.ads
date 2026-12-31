--  See opt_op_hiding.adb. The user-defined operators return 50 or more.

package Opt_Op_Hiding_P is
   type K is range -100 .. 100;
   function "+" (L, R : null or K) return null or K is
     (if L = null or else R = null then null else 50);
   function "-" (L : K; R : null or K) return K is (51);
   function "abs" (L : null or K) return null or K is (52);
   function "<" (L, R : null or K) return Boolean is (True);

   --  Only the private part and the children see "*"

   type P is range -100 .. 100;
   function Spec_Default (Q : P := 5) return P is (Q * 2);
   function In_Body (Q : P) return P;
   procedure In_Subunit (Q : P; R : out P);

   type M is mod 256;
   type NS is new String;
   type Fl is digits 6;
private
   function "*" (L, R : null or P) return null or P is (53);
end Opt_Op_Hiding_P;
