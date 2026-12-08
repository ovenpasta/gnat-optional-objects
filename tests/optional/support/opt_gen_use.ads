--  Helper for opt_nat_generic_use.adb: generic units that use optional
--  objects declared outside of them (a global optional object, and optional
--  objects passed as parameters of a subtype declared outside)

package Opt_Gen_Use is
   type Node is record
      Data : Integer := 0;
      Name : String (1 .. 3) := "abc";
      Left : null or Node;
   end record;

   subtype Opt_Node is null or Node;

   G : null or Node;

   generic
      Step : Integer;
   procedure Bump (O : in out Opt_Node);
   --  Adds Step to O.Data and to G.Left.Data, copies O into G.Left.Left

   generic
      Init : Integer;
   package Ops is
      Snapshot : Integer := (if G = null then -1 else G.Data + Init);
      function Depth (O : Opt_Node) return Natural;
      function Same (O : Opt_Node) return Boolean is (O = G);
      procedure Graft (O : in out Opt_Node);
      --  O.Left := G (a copy), then changes G.Left.Data
   end Ops;

   procedure Local_Instances;
   --  Instances of Bump and Ops in a subprogram of this unit

   procedure Bump_1 (O : in out Opt_Node);
   --  Renaming of the library-level instance of Bump in the body
end Opt_Gen_Use;
