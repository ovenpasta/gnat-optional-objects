with Ada.Finalization;
package Opt_Pin_Imp_P is
   type C is new Ada.Finalization.Controlled with record
      Kill : Boolean := False;
      Pad  : String (1 .. 32) := (others => 'p');
   end record;
   overriding procedure Finalize (O : in out C);
   type Node is record
      P    : C;
      Left : null or Node;
   end record;
   X : null or Node;
end Opt_Pin_Imp_P;
