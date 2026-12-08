with Ada.Text_IO; use Ada.Text_IO;

package body Opt_Edge_Pkg is
   X : null or Rec;

   procedure Run is
      Y : null or Rec;
   begin
      Y := X;
      Put_Line ("opt_edge_pkg ok");
   end Run;
end Opt_Edge_Pkg;
