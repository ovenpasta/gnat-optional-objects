--  Non-interference corpus (review6/corpus/src/c05w_expr_workaround.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Expression trees as a variant record with optional sub-expressions:
--  evaluation by case on the kind, constant folding that replaces nodes
--  in place (the node being replaced is the in out formal itself, the
--  value read comes from a different node), simplification X := X.Left,
--  derivative construction, printing.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C05w_Expr_Workaround is

   type Kind is (Num, Var, Add, Mul, Neg);

   type Expr (K : Kind := Num) is record
      case K is
         when Num =>
            Value : Integer;
         when Var =>
            Name : Character;
         when Add | Mul =>
            Left, Right : null or Expr;
         when Neg =>
            Operand : null or Expr;
      end case;
   end record;

   subtype E is null or Expr;

   function N (V : Integer) return E is (Expr'(K => Num, Value => V));
   function V (C : Character) return E is (Expr'(K => Var, Name => C));
   function "+" (L, R : E) return E is (Expr'(Add, L, R));
   function "*" (L, R : E) return E is (Expr'(Mul, L, R));
   function "-" (O : E) return E is (Expr'(K => Neg, Operand => O));

   function Id (X : E) return E is (X);
   function Eval (X : E; At_X : Integer) return Integer is
   begin
      case X.K is
         when Num => return X.Value;
         when Var => return At_X;
         when Add => return Eval (X.Left, At_X) + Eval (X.Right, At_X);
         when Mul => return Eval (X.Left, At_X) * Eval (X.Right, At_X);
         when Neg => return -Eval (X.Operand, At_X);
      end case;
   end Eval;

   function Image (X : E) return String is
   begin
      if X = null then
         return "?";
      end if;
      case X.K is
         when Num => return X.Value'Image;
         when Var => return " " & X.Name;
         when Add => return " (" & Image (X.Left) & " +" & Image (X.Right) & ")";
         when Mul => return " (" & Image (X.Left) & " *" & Image (X.Right) & ")";
         when Neg => return " -" & Image (X.Operand);
      end case;
   end Image;

   function Is_Num (X : E; Val : Integer) return Boolean is
     (X /= null and then X.K = Num and then X.Value = Val);

   procedure Fold (X : in out E) is
   begin
      case X.K is
         when Num | Var =>
            null;
         when Neg =>
            Fold (X.Operand);
            if X.Operand.K = Num then
               X := N (-X.Operand.Value);
            end if;
         when Add | Mul =>
            Fold (X.Left);
            Fold (X.Right);
            if X.Left.K = Num and then X.Right.K = Num then
               X := N (Eval (X, 0));
            elsif X.K = Add and then Is_Num (X.Left, 0) then
               X := Id (X.Right);
            elsif X.K = Add and then Is_Num (X.Right, 0) then
               X := Id (X.Left);
            elsif X.K = Mul and then Is_Num (X.Left, 1) then
               X := Id (X.Right);
            elsif X.K = Mul and then Is_Num (X.Right, 1) then
               X := Id (X.Left);
            elsif X.K = Mul
              and then (Is_Num (X.Left, 0) or else Is_Num (X.Right, 0))
            then
               X := N (0);
            end if;
      end case;
   end Fold;

   function Derive (X : E) return E is
   begin
      case X.K is
         when Num => return N (0);
         when Var => return N (1);
         when Add => return Derive (X.Left) + Derive (X.Right);
         when Mul =>
            return (Derive (X.Left) * X.Right) + (X.Left * Derive (X.Right));
         when Neg => return -Derive (X.Operand);
      end case;
   end Derive;

   procedure Substitute (X : in out E; By : E) is
   begin
      case X.K is
         when Var => X := By;
         when Num => null;
         when Add | Mul =>
            Substitute (X.Left, By);
            Substitute (X.Right, By);
         when Neg => Substitute (X.Operand, By);
      end case;
   end Substitute;

   P, D, Q : E;
begin
   P := (N (3) * (V ('x') * V ('x'))) + ((N (2) * V ('x')) + (-N (5)));
   Put_Line ("p =" & Image (P));
   Put_Line ("p(2) =" & Eval (P, 2)'Image);
   D := Derive (P);
   Put_Line ("d =" & Image (D));
   Fold (D);
   Put_Line ("folded d =" & Image (D));
   Put_Line ("d(2) =" & Eval (D, 2)'Image);
   Q := P;
   Substitute (Q, N (2));
   Put_Line ("q =" & Image (Q));
   Fold (Q);
   Put_Line ("folded q =" & Image (Q));
   Substitute (P.Right, V ('y') + N (0));
   Fold (P.Right);
   Put_Line ("p' =" & Image (P));
   P := Id (P.Left.Right);
   Put_Line ("p'' =" & Image (P) & " =" & Eval (P, 4)'Image);
   D := null;
   Fold (P);
   P := -(P * N (1));
   Fold (P);
   Put_Line ("final =" & Image (P));
end Opt_Corpus_C05w_Expr_Workaround;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: p = ( ( 3 * ( x * x)) + ( ( 2 * x) + - 5))
--  OUTPUT: p(2) = 11
--  OUTPUT: d = ( ( ( 0 * ( x * x)) + ( 3 * ( ( 1 * x) + ( x * 1)))) + ( ( ( 0 * x) + ( 2 * 1)) + - 0))
--  OUTPUT: folded d = ( ( 3 * ( x + x)) + 2)
--  OUTPUT: d(2) = 14
--  OUTPUT: q = ( ( 3 * ( 2 * 2)) + ( ( 2 * 2) + - 5))
--  OUTPUT: folded q = 11
--  OUTPUT: p' = ( ( 3 * ( x * x)) + ( ( 2 * y) +-5))
--  OUTPUT: p'' = ( x * x) = 16
--  OUTPUT: final = - ( x * x)

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: p = ( ( 3 * ( x * x)) + ( ( 2 * x) + - 5))
--  OUTPUT: p(2) = 11
--  OUTPUT: d = ( ( ( 0 * ( x * x)) + ( 3 * ( ( 1 * x) + ( x * 1)))) + ( ( ( 0 * x) + ( 2 * 1)) + - 0))
--  OUTPUT: folded d = ( ( 3 * ( x + x)) + 2)
--  OUTPUT: d(2) = 14
--  OUTPUT: q = ( ( 3 * ( 2 * 2)) + ( ( 2 * 2) + - 5))
--  OUTPUT: folded q = 11
--  OUTPUT: p' = ( ( 3 * ( x * x)) + ( ( 2 * y) +-5))
--  OUTPUT: p'' = ( x * x) = 16
--  OUTPUT: final = - ( x * x)

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: p = ( ( 3 * ( x * x)) + ( ( 2 * x) + - 5))
--  OUTPUT: p(2) = 11
--  OUTPUT: d = ( ( ( 0 * ( x * x)) + ( 3 * ( ( 1 * x) + ( x * 1)))) + ( ( ( 0 * x) + ( 2 * 1)) + - 0))
--  OUTPUT: folded d = ( ( 3 * ( x + x)) + 2)
--  OUTPUT: d(2) = 14
--  OUTPUT: q = ( ( 3 * ( 2 * 2)) + ( ( 2 * 2) + - 5))
--  OUTPUT: folded q = 11
--  OUTPUT: p' = ( ( 3 * ( x * x)) + ( ( 2 * y) +-5))
--  OUTPUT: p'' = ( x * x) = 16
--  OUTPUT: final = - ( x * x)

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: p = ( ( 3 * ( x * x)) + ( ( 2 * x) + - 5))
--  OUTPUT: p(2) = 11
--  OUTPUT: d = ( ( ( 0 * ( x * x)) + ( 3 * ( ( 1 * x) + ( x * 1)))) + ( ( ( 0 * x) + ( 2 * 1)) + - 0))
--  OUTPUT: folded d = ( ( 3 * ( x + x)) + 2)
--  OUTPUT: d(2) = 14
--  OUTPUT: q = ( ( 3 * ( 2 * 2)) + ( ( 2 * 2) + - 5))
--  OUTPUT: folded q = 11
--  OUTPUT: p' = ( ( 3 * ( x * x)) + ( ( 2 * y) +-5))
--  OUTPUT: p'' = ( x * x) = 16
--  OUTPUT: final = - ( x * x)
