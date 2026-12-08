with Ada.Strings.Text_Buffers;
with GNAT.Dynamic_Tables;
package Opt_Inert_P is
   type Color is (Red, Green)
     with Put_Image => Color_Image;
   procedure Color_Image
     (Buffer : in out Ada.Strings.Text_Buffers.Root_Buffer_Type'Class;
      Arg    : Color);

   type Plain is (Blue, Black);

   type Rec is record
      S : String (1 .. 32) := (others => 'a');
   end record;
   X : null or Rec;

   Armed : Boolean := False;

   function Default_V return Integer;
   --  If Armed, releases X

   type Elem is record
      V : Integer := Default_V;   --  user code in the default initialization
   end record;

   package Tab is new GNAT.Dynamic_Tables
     (Table_Component_Type => Elem,
      Table_Index_Type     => Positive,
      Table_Low_Bound      => 1,
      Table_Initial        => 2,
      Table_Increment      => 100);

   type Holder is record
      Vals : Tab.Table_Type (1 .. 8) := (others => (V => 7));
   end record;
   Y : null or Holder;
end Opt_Inert_P;
