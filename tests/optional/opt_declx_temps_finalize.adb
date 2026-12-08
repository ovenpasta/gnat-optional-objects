--  Review 11 (spot check of the classifier stock_declx_finalize, fuzz seeds
--  4009560 and 4017660, reduced): temporaries declared in the actions of an
--  expression with an elementary value by the expansion of optional
--  objects (the aggregates of the actuals of F1, the result of Mk_Tree
--  captured by reference before the other actuals of F2 are evaluated)
--  were attached to the finalization master of the enclosing block and
--  finalized when it was left, after their storage had ended (ASan
--  stack-use-after-scope in TarrBFD / nodeNIF). They are now finalized at
--  the end of the actions (Finalize_Declare_Expression_Objects). Expected:
--  no ASan report, the output below.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Declx_Temps_Finalize is
   type Leaf is record
      K : Integer := 0;
      S : String (1 .. 4) := "leaf";
   end record;
   subtype OLeaf is null or Leaf;
   type Node is record
      K : Integer := 0;
      L : OLeaf;
      Left, Right : null or Node;
   end record;
   subtype Tree is null or Node;
   type Arr is array (1 .. 3) of OLeaf;
   type Kind is (KA, KB, KC);
   type VRec (D : Kind := KA) is record
      K : Integer := 0;
      case D is
         when KA => Ov : OLeaf;
         when others => null;
      end case;
   end record;
   G  : Tree;
   GN : Node;
   GA : Arr;
   function Mk_Tree (D : Natural; K : Integer) return Tree is
     (if D = 0 then null else
      Node'(K => K, L => Leaf'(K => K + D, others => <>),
            Left => Mk_Tree (D - 1, K + 1), Right => null));
   function F1 (A0 : Arr; A1 : OLeaf; A2 : Arr) return Integer is
     (if A1 = null then 0 else A1.K);
   function F2 (A0 : Tree; A1 : String; A2 : Arr) return Integer is
     (if A0 = null then A1'Length else A0.K + A1'Length);
   procedure P1 (A0 : Integer; A1 : VRec) is
   begin
      Put_Line ("P1" & A0'Image & A1.K'Image);
   end P1;
   procedure P2 (A1 : String; N : Integer) is
   begin
      case N mod 3 is
         when 1 =>
            if GN.Right /= null then
               P1 ((declare C24 : constant Integer := Boolean'Pos (for all E of A1 => E > 'a'); begin C24 + F1 ((others => null), Leaf'(K => GN.Right.K, S => "wydd"), Arr'(for J in Arr'Range => Leaf'(K => J, others => <>)))), VRec'(D => KC, K => N));
            end if;
         when others =>
            null;
      end case;
   end P2;
begin
   GN.Right := Node'(K => 7, L => null, Left => null, Right => null);
   G := Mk_Tree (2, 1);
   P2 ("bcd", 4);
   if G /= null and then G.L /= null then
      case ((if 3 <= G.K + 2 then F2 (Mk_Tree (2, 1), G.L.S, GA) else 0)) mod 3 is
         when 0 => Put_Line ("zero");
         when others => Put_Line ("other");
      end case;
   end if;
   Put_Line ("done");
end Opt_Declx_Temps_Finalize;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: P1 8 4
--  OUTPUT: other
--  OUTPUT: done
--  TEST: run -gnatX0 -O2
--  OUTPUT: P1 8 4
--  OUTPUT: other
--  OUTPUT: done
