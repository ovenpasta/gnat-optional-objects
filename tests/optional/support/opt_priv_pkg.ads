--  Helper for opt_priv_types.adb: a private type whose full view has a
--  controlled component, with a user-defined "=" in the visible part, used
--  in a null inclusion of the package itself before its full view

with Ada.Finalization;
package Opt_Priv_Pkg is
   type T is private;
   function Make (I : Integer) return T;
   function Val (X : T) return Integer;
   function "=" (L, R : T) return Boolean;
   Live, Copies : Integer := 0;
   type Opt_T_Holder is record
      X : null or T;
   end record;
private
   type C is new Ada.Finalization.Controlled with record
      Id : Integer := 0;
   end record;
   overriding procedure Adjust (X : in out C);
   overriding procedure Finalize (X : in out C);
   overriding procedure Initialize (X : in out C);
   type T is record
      V : C;
      K : Integer := 0;
   end record;
end Opt_Priv_Pkg;
