with Ada.Text_IO; use Ada.Text_IO;

package body Opt_Scalar_Unit_P is
   procedure P (X : null or Integer) is
   begin
      if X = null then
         Put_Line ("null");
      else
         Put_Line (Integer'Image (X));
      end if;
   end P;

   procedure Fill (X : out null or Color; Y : in out null or Integer) is
   begin
      X := Blue;
      Y := null;
   end Fill;

   function F (I : Integer) return null or Integer is
   begin
      return (if I > 0 then I else null);
   end F;

   procedure D (X : null or Integer := 3) is
   begin
      P (X);
   end D;
end Opt_Scalar_Unit_P;
