--  FALSE POSITIVE (review 11, fuzz seed 3006152, reduced): the call
--  P1 (VRec'(D => KA, K => 0, Ov => Leaf'(K => 1, S => GN.L.S)), GN.L),
--  where P1 sets its out formal A2 (GN.L) to null. The name GN.L.S of the
--  component of the aggregate allocated for Ov is evaluated before the
--  allocation by a renaming (Hoist_Allocator_Calls), which pinned the
--  block of GN.L until the end of the call, so A2 := null raised "optional
--  object is in use". The renaming is used only in the allocator, which
--  copies the value into the new block: the pin is now removed after the
--  declaration of the allocator. Case 2: the out actual is a part of the
--  same block as the renamed component (GH.L, renamed GH.L.S): the block
--  is not released by P1 (only its own L is), no exception either.
--  Expected: no exception. Case 3: another component of the aggregate
--  reads the same name (K => GN.L.K, assigned by the expansion of the
--  aggregate, not renamed): the dereferences share the pin; until review
--  12 it was held during the call and P1 raised Program_Error (a known
--  false positive). The assignment copies an elementary value into the
--  temporary of the aggregate, so the pin is now removed after the last
--  of these actions (fuzz seed 7213684, see opt_pin_fp_aggregate_copy).
--  Expected: no exception either.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fp_Alloc_Rename is
   subtype Str4 is String (1 .. 4);
   type Leaf is record
      K : Integer := 0;
      S : Str4 := "leaf";
   end record;
   subtype OLeaf is null or Leaf;
   type Kind is (KA, KB);
   type VRec (D : Kind := KA) is record
      K : Integer := 0;
      case D is
         when KA => Ov : OLeaf;
         when KB => null;
      end case;
   end record;
   type Node is record
      L : OLeaf;
      R : null or Node;
   end record;
   GN : Node;
   procedure P1 (A1 : in VRec; A2 : out OLeaf) is
   begin
      A2 := null;
      if A1.D = KA and then A1.Ov /= null then
         Put_Line ("P1 " & A1.Ov.S & A1.Ov.K'Image);
      end if;
   end P1;
begin
   GN.L := Leaf'(1, "abcd");
   P1 (VRec'(D => KA, K => 0, Ov => Leaf'(K => 1, S => GN.L.S)), GN.L);
   Put_Line ("1 " & Boolean'Image (GN.L = null));
   GN.R := Node'(L => Leaf'(2, "efgh"), R => null);
   P1 (VRec'(D => KA, K => 0, Ov => Leaf'(K => 2, S => GN.R.L.S)), GN.R.L);
   Put_Line ("2 " & Boolean'Image (GN.R.L = null));
   GN.L := Leaf'(3, "ijkl");
   begin
      P1 (VRec'(D => KA, K => GN.L.K, Ov => Leaf'(K => 3, S => GN.L.S)), GN.L);
   exception
      when Program_Error => Put_Line ("3 PE");
   end;
   Put_Line ("3 " & Boolean'Image (GN.L = null));
end Opt_Pin_Fp_Alloc_Rename;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: P1 abcd 1
--  OUTPUT: 1 TRUE
--  OUTPUT: P1 efgh 2
--  OUTPUT: 2 TRUE
--  OUTPUT: P1 ijkl 3
--  OUTPUT: 3 TRUE
--  TEST: run -gnatX0 -O2
--  OUTPUT: P1 abcd 1
--  OUTPUT: 1 TRUE
--  OUTPUT: P1 efgh 2
--  OUTPUT: 2 TRUE
--  OUTPUT: P1 ijkl 3
--  OUTPUT: 3 TRUE
