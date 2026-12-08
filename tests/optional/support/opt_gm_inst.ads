--  Instances of opt_gm_main.adb, in a third unit

with Opt_Gm_Gen;
with Opt_Gm_Types; use Opt_Gm_Types;

package Opt_Gm_Inst is
   package Pairs is new Opt_Gm_Gen (Pair, Img);
   package Secrets is new Opt_Gm_Gen (Secret, Img);
   function Str (S : String) return String is (S);
   package Strings is new Opt_Gm_Gen (String, Str);
end Opt_Gm_Inst;
