--  Used by opt_invariant_freeze: at library level, an object, 'Size or a
--  protected component freezes a record with a component null or T, before the
--  type T of a nested package

with Opt_Invariant_Inherited_P; use Opt_Invariant_Inherited_P;

package Opt_Invariant_Freeze_P is

   package Visible is
      type T is new Root with null record;
   end Visible;

   package Extension is
      type T is new Root with private;
   private
      type T is new Root with null record;
   end Extension;

   type Rec is private;
   type Arr is private;
   type Prot_Rec is private;

   procedure Set (X : in out Rec; I : Integer);
   procedure Set (X : in out Arr; I : Integer);
   procedure Set (X : in out Prot_Rec; I : Integer);

private

   type Rec is record
      C : null or Visible.T;
   end record;

   Object : Rec;

   type Arr is array (1 .. 1) of null or Extension.T;

   Size_Known : constant Boolean := Arr'Size > 0;

   type Prot_Rec is record
      C : null or Extension.T;
   end record;

   protected Prot is
      procedure Clear;
   private
      Data : Prot_Rec;
   end Prot;

end Opt_Invariant_Freeze_P;
