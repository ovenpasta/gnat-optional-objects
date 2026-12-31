--  Used by opt_invariant_inherited: types that inherit class-wide invariants

package Opt_Invariant_Inherited_P is

   Checks : Integer := 0;

   Strict : Boolean := True;
   --  The invariants hold for all values if it is False, so that a wrong value
   --  can be assigned to a component: only the check of the enclosing object
   --  detects it.

   type Root is tagged private with Type_Invariant'Class => Valid (Root);
   function Valid (X : Root) return Boolean;
   procedure Set (X : in out Root; I : Integer);

   type Iface is interface with Type_Invariant'Class => Valid_I (Iface);
   function Valid_I (X : Iface) return Boolean is abstract;

private

   type Root is tagged record
      A : Integer := 1;
   end record;

end Opt_Invariant_Inherited_P;
