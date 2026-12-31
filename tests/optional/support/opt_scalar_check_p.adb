with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Scalar_Check_P is
   procedure P (X : null or Integer) is
   begin
      if X = null then
         Put_Line ("P null");
      else
         Put_Line ("P" & Integer'Image (X));
      end if;
   end P;

   procedure Q (X : in out null or Color; Y : out null or Pos) is
   begin
      if X = null then
         X := Red;
         Y := null;
      else
         X := null;
         Y := 10;
      end if;
   end Q;

   function F (I : Integer) return null or Integer is
   begin
      return (if I > 0 then I else null);
   end F;

   procedure D (X : null or Integer := 3) is
   begin
      P (X);
   end D;
end Opt_Scalar_Check_P;
