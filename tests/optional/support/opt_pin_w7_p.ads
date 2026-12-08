with Ada.Finalization;
package Opt_Pin_W7_P is
   type C is new Ada.Finalization.Controlled with record
      Kill : Boolean := False;
      Pad  : String (1 .. 32) := (others => 'p');
   end record;
   overriding procedure Adjust (O : in out C);
   type Node is record
      P    : C;
      Data : Integer := 0;
      Left : null or Node;
   end record;
   X, Y : null or Node;
end Opt_Pin_W7_P;
