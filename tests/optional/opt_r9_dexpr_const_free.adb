--  review 8 fuzz: constant of an optional type in a declare expression:
--  finalized at the end of the expression, not after its storage is gone.
--  (source: tools/review8/fuzz/repro/declare_expr_const_invalid_free_o2.adb)

--  Fuzzer finding, seed 22 of the first sweep (reduced automatically with
--  reduce.py; the remaining lines are layout-sensitive: removing almost
--  anything else hides the symptom because it depends on stack slot reuse).
--  Root cause shown deterministically by asan_declare_expr_const_in_aggregate.adb:
--  the constant C48 of a declare expression of an optional type, used in an
--  aggregate actual, is finalized after its scope has ended, so the
--  generated release frees whatever pointer is in the dead stack slot.
--  Check ON (default), no access types, no unchecked features.
--
--  Commands: gnatmake -q -f -gnatX0 -g -O2 declare_expr_const_invalid_free_o2.adb
--            valgrind -q ./declare_expr_const_invalid_free_o2
--  Actual:   ==N== Invalid free() / delete / delete[] / realloc()
--              by __gnat_free (s-memory.adb:120)
--              by declare_expr_const_invalid_free_o2 (...adb:<line of the P1 call>)
--             Address ... is in the Text segment ... <..holderNIFD..>
--            (in the unreduced program the run died with
--            "munmap_chunk(): invalid pointer" / "PE ... unhandled signal")
--  Expected: "enter P1" twice, no valgrind error.
--  Also with -gnatp (not interference-related). Stock GNAT shows the same
--  stack-use-after-scope with a controlled constant (see
--  asan_declare_expr_const_in_aggregate_pristine_also.adb), so the root
--  cause is pre-existing; with optionals it turns into a heap invalid free.
--  Possibly the same root cause as the known item "declare-expression
--  constant A : constant Opt := B (5) raising PE at finalization".

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_R9_Dexpr_Const_Free is
   subtype Str4 is String (1 .. 4);
   procedure Tr (S : String) is
   begin
      Put_Line (S);
   end Tr;
   function Img (I : Integer) return String is (Integer'Image (I));
   function Img4 (I : Integer) return Str4 is
      S : constant String := Integer'Image (abs I mod 1000) & "    ";
   begin
      return S (S'First .. S'First + 3);
   end Img4;

   type Vec is array (Positive range <>) of Integer;
   type Leaf is record
      K : Integer := 0;
      S : Str4 := "leaf";
   end record;
   function "=" (A, B : Leaf) return Boolean;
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

   GL : OLeaf;

   GH : Holder;
   GA : Arr;
   GN : Node;


   function Sum_V (V : OVec) return Integer is

   begin
      if V = null then
         return -1;
      end if;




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
   function "=" (A, B : Leaf) return Boolean is
   begin

      return A.K = B.K and then A.S = B.S;
   end "=";

































































































   procedure P1 (A0 : in out VRec; A1 : in OHolder) is


   begin
      Tr ("enter P1");














   end P1;


































   LR : VRec;

begin

   G := Holder'(Cnt => 1, Items => (1 => Leaf'(K => 11, S => "it01", others => <>), others => null), V => Mk_Vec (4, 3), T => Mk_Tree (3, 20), R => (D => KA, K => 5, Ov => Leaf'(K => 6, S => "ovov", others => <>)), S => "gggg");






   GN := Node'(K => 1, L => GL, Left => GT, Right => Mk_Tree (2, 60));









































































   begin











      if GN.Right /= null then
         if GN.Right.Right = null then
            null;





         else

            for I47 in 1 .. 2 loop






               if (G /= null) and then (G.T /= null) and then (G.T.Left /= null) then
                  P1 (LR, Holder'(Cnt => (declare C48 : constant OLeaf := GH.Items (2); begin Leaf_K (C48)), Items => (GA with delta 1 => G.T.Left.L), V => GH.V, T => Node'(K => 0, L => Leaf'(K => 0, S => Img4 (7)), Left => null, Right => null), R => VRec'(D => KC, K => 1), S => Img4 (9)));
               end if;
            end loop;
         end if;
      end if;






   end;












end Opt_R9_Dexpr_Const_Free;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: enter P1
--  OUTPUT: enter P1

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: enter P1
--  OUTPUT: enter P1
