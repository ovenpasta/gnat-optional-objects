with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Pin_Byref_P is
   procedure Release is
   begin
      X := null;
      declare
         Junk : null or Rec := (F => 77, A => (others => 77));
      begin
         null;
      end;
   end Release;

   procedure P_Aliased (V : aliased Integer) is
   begin
      Release;
      Put_Line ("P_Aliased sees" & V'Image);
   end P_Aliased;

   function G_Aliased (V : aliased Integer) return Integer is
   begin
      Release;
      return V;
   end G_Aliased;

   procedure P_Fortran (V : Integer) is
   begin
      Release;
      Put_Line ("P_Fortran sees" & V'Image);
   end P_Fortran;

   procedure P_Mech (V : Integer) is
   begin
      Release;
      Put_Line ("P_Mech sees" & V'Image);
   end P_Mech;

   function G_Copy (V : Integer) return Integer is
   begin
      Release;
      return V;
   end G_Copy;
end Opt_Pin_Byref_P;
