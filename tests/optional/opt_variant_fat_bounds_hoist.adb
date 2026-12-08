--  Fuzz seed 3003887 (review 11, full gate at a5a342772: rc1_na,
--  mismatch_a0_na; again seed 6000105 in the first gate run of review 11:
--  storage_error_a2), reduced with reduce.py (predicate: Storage_Error at
--  -O2, none at -O0). FIXED in gigi (decl.cc, see below).
--
--  Command:  gnatmake -q -f -gnatX0 -g -O2 o2_variant_fat_bounds_hoist.adb
--            ./o2_variant_fat_bounds_hoist
--  Was:      raised STORAGE_ERROR : stack overflow or erroneous memory access
--            (SIGSEGV at the loop "for E21 of LV loop if (GR.D = KB) and then
--            (GR.Vv /= null) and then (GR.Vv'Length > 0) then ...", GR of
--            variant KA)
--  Expected: CE main 3: ... access check failed (as at -O0).
--
--  Analysis: the expanded code is correct (every access to GR.Vv is under
--  GR.D = KB). GCC's loop invariant motion (lim2) moved the loads of the
--  bounds of the fat pointer GR.Vv._p (P_BOUNDS->UB0, ->LB0) out of the loop,
--  above the test of GR.D: gigi marks the dereference of the bounds of a fat
--  pointer as not trapping (a fat pointer always designates valid bounds,
--  the null one designates static null bounds, see convert_to_fat_pointer in
--  gcc-interface/utils.cc), which does not hold for the storage of an
--  inactive variant (here 0: the bounds of Vv overlap nothing of variant
--  KA). The pristine compiler hoists the same loads out of the same loop in
--  a conversion of this program to access types (no optional object;
--  -fdump-tree-lim2-details), but there the loads end up after the test
--  (other branch probabilities), and no failing pristine control could be
--  built. Fix: the bounds of the fat pointer of an array type that has an
--  optional wrapper are not marked as not trapping (gnat_to_gnu_entity,
--  E_Array_Type); the code of units without null inclusions is unchanged.
--  (Test copy of tools/fuzz/repro/o2_variant_fat_bounds_hoist.adb.)
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Variant_Fat_Bounds_Hoist is
   subtype Str4 is String (1 .. 4);
   procedure Tr (S : String) is
   begin
      Put_Line (S);
   end Tr;
   function Img (I : Integer) return String is (Integer'Image (I));
   Eq_Nuke : Integer := -1;
   type Vec is array (Positive range <>) of Integer;
   type Leaf is record
      K : Integer := 0;
      S : Str4 := "leaf";
   end record;
   subtype OLeaf is null or Leaf;
   subtype OVec is null or Vec;
   type Node is record
      K : Integer := 0;
      L : OLeaf;
      Left, Right : null or Node;
   end record;
   subtype Tree is null or Node;
   type Kind is (KA, KB, KC);
   type VRec (D : Kind := KA) is record
      K : Integer := 0;
      case D is
         when KA => Ov : OLeaf;
         when KB => Vv : OVec;
         when KC => null;
      end case;
   end record;
   type Arr is array (1 .. 2) of OLeaf;
   type Holder is record
      Cnt   : Integer := 0;
      Items : Arr;
      V     : OVec;
      T     : Tree;
      R     : VRec;
      S     : Str4 := "hold";
   end record;
   subtype OHolder is null or Holder;
   G  : OHolder;
   GT : Tree;
   GV : OVec;
   GL : OLeaf;
   GR : VRec;
   GH : Holder;
   GA : Arr;
   GN : Node;
   procedure Nuke_1 is
   begin
      Tr ("nuke 1");
   end Nuke_1;
   procedure Nuke_2 is
   begin
      Tr ("nuke 2");
   end Nuke_2;
   procedure Nuke_3 is
   begin
      Tr ("nuke 3");
   end Nuke_3;
   procedure Nuke_4 is
   begin
      Tr ("nuke 4");
   end Nuke_4;
   procedure Nuke (N : Positive) is
   begin
      case N is
         when others => null;
      end case;
   end Nuke;
   function NukeF (N : Positive) return Integer is
   begin
      return 1;
   end NukeF;
   function Sz (T : Tree) return Natural is
     (if T = null then 0 else 1 + Sz (T.Left) + Sz (T.Right));
   function Sum_V (V : OVec) return Integer is
      S : Integer := 0;
   begin
      return S;
   end Sum_V;
   function Leaf_K (L : OLeaf) return Integer is
     (if L = null then -1 else L.K);
   function Img_L (L : OLeaf) return String is
     (if L = null then "-" else "<" & Img (L.K) & " " & L.S & ">");
   function Img_V (V : OVec) return String is
     (if V = null then "-" else "[" & Img (V'Length) & ":" & Img (Sum_V (V)) & "]");
   function Img_T (T : Tree) return String is
     (if T = null then "." else "(" & Img_T (T.Left) & Img (T.K) & Img_L (T.L) & Img_T (T.Right) & ")");
   function Img_R (R : VRec) return String is
     (Kind'Image (R.D) & Img (R.K) & (case R.D is when KA => Img_L (R.Ov), when KB => Img_V (R.Vv), when KC => ""));
   function Img_A (A : Arr) return String is
      (Img_L (A (1)) & Img_L (A (2)));
   function Img_H (H : OHolder) return String is
     (if H = null then "nil" else "{" & Img (H.Cnt) & " " & Img_A (H.Items) & Img_V (H.V) & Img_T (H.T) & Img_R (H.R) & H.S & "}");
   function Mk_Vec (N : Natural; V : Integer) return Vec is
      R : Vec (1 .. N);
   begin
      return R;
   end Mk_Vec;
   function Mk_Tree (D : Natural; K : Integer) return Tree is
     (if D = 0 then null else
      Node'(K => K, L => (if D mod 3 = 0 then null else Leaf'(K => K + D, S => "mktr", others => <>)),
            Left => Mk_Tree (D - 1, K + 1), Right => (if D > 1 then Mk_Tree (D - 1, K + 2 * D) else null)));
   subtype Small_K is Integer with Dynamic_Predicate => Small_K > -10_000;
   function Chk_Post (L : OLeaf) return Small_K
     with Post => Chk_Post'Result = Leaf_K (L);
   function Chk_Post (L : OLeaf) return Small_K is (Leaf_K (L));
   procedure G_Use (Tag : String) is
   begin
      Tr (Tag & Img (Leaf_K (GL)));
   end G_Use;
   LT : Tree;
   LV : OVec;
   LR : VRec;
   LN : Node;
   procedure Reset_All is
   begin
      Eq_Nuke := -1;
      LV := Mk_Vec (3, 1);
      LR := (D => KC, K => 3);
   end Reset_All;
begin
   begin
      Reset_All;
   exception
      when E : others => Tr ("reset: " & Exception_Information (E));
   end;
   begin
      if (LT /= null) and then (LT.Left /= null) and then (LT.Left.Left /= null) and then (LT.Left.Left.L /= null) then
         Tr ("v16" & Img (LT.Left.Left.L.S'Length));
      end if;
   exception
      when E : Program_Error => Tr ("PE main 0: " & Exception_Message (E));
   end;
   begin
      Tr ("phase 0 " & Img_H (G) & " " & Img_T (GT) & " " & Img_V (GV) & " " & Img_L (GL));
      Tr ("  " & Img_R (GR) & " " & Img_H (GH) & " " & Img_A (GA) & " " & Img_T (GN.Left));
   exception
      when E : others => Tr ("checkpoint: " & Exception_Information (E));
   end;
   begin
      Reset_All;
   exception
      when E : others => Tr ("reset: " & Exception_Information (E));
   end;
   begin
      if (G /= null) and then (LN.Left /= null) then
         G.T := LN.Left.Right;
      end if;
   exception
      when E : Program_Error => Tr ("PE main 1: " & Exception_Message (E));
      when E : Constraint_Error => Tr ("CE main 1: " & Exception_Message (E));
   end;
   begin
      Tr ("phase 1 " & Img_H (G) & " " & Img_T (GT) & " " & Img_V (GV) & " " & Img_L (GL));
   exception
      when E : others => Tr ("checkpoint: " & Exception_Information (E));
   end;
   begin
      Reset_All;
   exception
      when E : others => Tr ("reset: " & Exception_Information (E));
   end;
   begin
      Reset_All;
   exception
      when E : others => Tr ("reset: " & Exception_Information (E));
   end;
   begin
      if LV /= null then
         for E21 of LV loop
            if (GR.D = KB) and then (GR.Vv /= null) and then (GR.Vv'Length > 0) then
               E21 := (E21 + Boolean'Pos (GR.Vv (GR.Vv'First) < 4)) mod 1000;
            end if;
         end loop;
      end if;
      LT.Left.L := GT.Left.Right.L;
   exception
      when E : Program_Error => Tr ("PE main 3: " & Exception_Message (E));
      when E : Constraint_Error => Tr ("CE main 3: " & Exception_Message (E));
   end;
   begin
      Reset_All;
   exception
      when E : others => Tr ("reset: " & Exception_Information (E));
   end;
exception
   when E : others => Tr ("UNHANDLED " & Exception_Information (E));
end Opt_Variant_Fat_Bounds_Hoist;

--  TEST: run -gnatX0 -O2
--  OUTPUT: phase 0 nil . - -
--  OUTPUT:   KA 0- { 0 ---.KA 0-hold} -- .
--  OUTPUT: phase 1 nil . - -
--  OUTPUT: CE main 3: opt_variant_fat_bounds_hoist.adb:209 access check failed
--  TEST: run -gnatX0
--  OUTPUT: phase 0 nil . - -
--  OUTPUT:   KA 0- { 0 ---.KA 0-hold} -- .
--  OUTPUT: phase 1 nil . - -
--  OUTPUT: CE main 3: opt_variant_fat_bounds_hoist.adb:209 access check failed
