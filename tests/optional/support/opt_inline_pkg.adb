--  Helper for opt_run_inline.adb (review2/m/mm.adb): inlined subprograms
--  with null inclusions in their declarative parts

package body Opt_Inline_Pkg is
   Y : null or T;
   procedure P is
      type L is record I : Integer; Next : null or L; end record;
      X : null or L;
      Y : array (1 .. 3) of null or L;
      W : null or T;
   begin
      for I in Y'Range loop
         Y (I) := X;
      end loop;
      W := Opt_Inline_Pkg.X;
   end P;
   procedure P2 is
      V : array (1 .. 2) of null or T;
   begin
      V (1) := Y;
      V (2) := V (1);
   end P2;
end Opt_Inline_Pkg;
