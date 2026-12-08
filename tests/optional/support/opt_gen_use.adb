with Ada.Text_IO; use Ada.Text_IO;

package body Opt_Gen_Use is

   ----------
   -- Bump --
   ----------

   procedure Bump (O : in out Opt_Node) is
   begin
      O.Data := O.Data + Step;
      G.Left.Data := G.Left.Data + Step;
      G.Left.Left := O;
      if G.Left.Left /= null and then G.Left.Left.Name = O.Name then
         O.Name (1) := 'X';
      end if;
      G.Data := G.Left.Left.Data;
   end Bump;

   ---------
   -- Ops --
   ---------

   package body Ops is
      function Depth (O : Opt_Node) return Natural is
        (if O = null then 0 else 1 + Depth (O.Left));

      procedure Graft (O : in out Opt_Node) is
      begin
         O.Left := G;
         G.Left.Data := Init;
         G.Left.Name := "ops";
      end Graft;
   begin
      if G /= null then
         G.Data := G.Data + Init;
      end if;
   end Ops;

   procedure Bump_1_Inst is new Bump (1);
   procedure Bump_1 (O : in out Opt_Node) renames Bump_1_Inst;

   ---------------------
   -- Local_Instances --
   ---------------------

   procedure Local_Instances is
      procedure Bump_2 is new Bump (2);
      package Ops_3 is new Ops (3);
      O : Opt_Node := Node'(Data => 10, Name => "loc", Left => null);
   begin
      Bump_2 (O);
      Ops_3.Graft (O);
      Put_Line ("local:" & O.Data'Image & " " & O.Name & Ops_3.Snapshot'Image
                & Ops_3.Depth (O)'Image & Ops_3.Depth (G)'Image
                & " " & O.Left.Left.Name & O.Left.Left.Data'Image
                & G.Left.Data'Image & " " & G.Left.Name
                & " " & Boolean'Image (Ops_3.Same (O.Left)));
   end Local_Instances;

end Opt_Gen_Use;
