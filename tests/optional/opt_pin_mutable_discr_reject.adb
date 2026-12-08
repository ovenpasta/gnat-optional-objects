--  Review 11, item 3: a component that depends on a discriminant that may
--  change in place (a variant of a record component whose subtype is not
--  constrained, or an array component whose bounds depend on such a
--  discriminant), inside the value of an optional object. A pin keeps the
--  block but not the discriminant: the checks made before a call that
--  changes it (X.Sub := ..., X.R := ...) would be stale when the component
--  is used after the call, which wrote a new block into an element that no
--  longer exists (a leak), or the value of an elementary component over the
--  optional component of another variant (Inc (X.R.Z), the copy back of
--  the in out actual passed by copy: an invalid release later). The
--  verifier now rejects these shapes (reason 10, see Mutable_Dependent).
--  The shapes where the name is evaluated again after the call, or used
--  before it, are accepted (opt_pin_discr_array_stale.adb for the
--  designated object, constrained, X.Sub.B (I) := F (1) here).
procedure Opt_Pin_Mutable_Discr_Reject is
   type Leaf is record
      K : Integer := 0;
   end record;
   type Cell is record
      K : Integer := 0;
      L : null or Leaf;
   end record;
   subtype Len is Natural range 0 .. 10;
   type Cell_Array is array (Positive range <>) of Cell;
   type Int_Array is array (Positive range <>) of Integer;
   type Inner (N : Len := 0) is record
      A : Cell_Array (1 .. N);
      B : Int_Array (1 .. N);
   end record;
   type Kind is (KA, KB);
   type VRec (D : Kind := KA) is record
      case D is
         when KA => Ov : null or Leaf;
         when KB => Z : Long_Long_Integer := 0;
      end case;
   end record;
   type Outer is record
      Sub : Inner;
      R   : VRec;
   end record;
   X : null or Outer;
   function F (I : Integer) return Integer is
   begin
      X.Sub := (N => 2, A => (others => (K => 0, L => null)), B => (others => 0));
      X.R := (D => KA, Ov => Leaf'(K => 3));
      return I;
   end F;
   function FL (I : Integer) return Long_Long_Integer is
     (Long_Long_Integer (F (I)));
   procedure Inc (V : in out Integer) is
   begin
      V := V + F (1);
   end Inc;
   procedure Inc_L (V : in out Long_Long_Integer) is
   begin
      V := V + FL (1);
   end Inc_L;
   I : Integer := 9;
begin
   X := Outer'(Sub => (N => 10, A => (others => (K => 5, L => null)), B => (others => 5)),
               R => (D => KB, Z => 7));
   X.Sub.A (I).L := Leaf'(K => F (1));
   Inc (X.Sub.B (I));
   Inc_L (X.R.Z);
   X.R.Z := X.R.Z + FL (1);
   X.Sub.B (I) := F (1);
end Opt_Pin_Mutable_Discr_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_pin_mutable_discr_reject.adb:62:04: error: code called at line 62 may change a discriminant on which the component depends while the reference is in use
--  EXPECT: opt_pin_mutable_discr_reject.adb:62:04: error: possible fix: evaluate the call into a constant declared before the statement
--  EXPECT: opt_pin_mutable_discr_reject.adb:63:09: error: code called at line 63 may change a discriminant on which the component depends while the reference is in use
--  EXPECT: opt_pin_mutable_discr_reject.adb:64:11: error: code called at line 64 may change a discriminant on which the component depends while the reference is in use
--  EXPECT: opt_pin_mutable_discr_reject.adb:65:13: error: code called at line 65 may change a discriminant on which the component depends while the reference is in use
--  NOT-EXPECT: opt_pin_mutable_discr_reject.adb:66
--  ERRORS: 12
