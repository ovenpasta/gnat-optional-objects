with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Type_Attr_G is
   procedure Show (X : U; Y : C := C'Last; Z : I := I'Value ("null");
                   S : String := "null")
   is
      N : Natural := 0;
      R : O := O'Value (S);
   begin
      for J in US'Range loop
         N := N + U'Pos (J);
      end loop;
      Put_Line (U'Image (X) & C'Image (Y) & I'Image (Z) & O'Image (R)
        & I'Image (3) & N'Image);
      R := O'Max (R, 3);
      Put_Line (O'Image (R));
   exception
      when Constraint_Error => Put_Line ("null operand");
   end Show;
end Opt_Type_Attr_G;
