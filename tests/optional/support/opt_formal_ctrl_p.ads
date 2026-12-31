with Ada.Finalization;
package Opt_Formal_Ctrl_P is
   type C is new Ada.Finalization.Controlled with record
      P : access Integer;
   end record;
   overriding procedure Adjust (X : in out C);
   overriding procedure Finalize (X : in out C);

   Live : Integer := 0;
   --  Values made by Make and Adjust, minus those finalized

   type R is record
      X : Integer;
      H : C;
   end record;
   function Make (I : Integer) return R;
   function "+" (L, Q : null or R) return R;
   function "-" (L, Q : R) return null or R;
   function F (L : null or R) return null or R;
end Opt_Formal_Ctrl_P;
