with Ada.Text_IO; use Ada.Text_IO;

package body Opt_Gp_Outer is

   procedure Plain (X : null or Shade) is
   begin
      Put_Line ("plain " & (if X = null then "null" else Shade'Image (X)));
   end Plain;

   package body Inner is
      procedure Set (X : null or Shade) is
      begin
         V := X;
         Plain (V);
         Plain (W);
      end Set;

      function Get return null or Shade is (V);
   end Inner;

end Opt_Gp_Outer;
