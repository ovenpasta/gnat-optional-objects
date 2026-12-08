--  Corpus 2 (tools/review7/c/src/d35_simplify.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Symbolic simplifier for boolean / arithmetic terms held in a variant
--  record with optional operands. Rewrites are done in place, in the
--  natural style: X := Simplify (X), X.Left := Simplify (X.Left), and
--  X := X.Left / X := X.Right to drop neutral elements (self-assignment
--  through the variant part), plus normalisation (constants to the right),
--  De Morgan pushes and a fixpoint loop.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D35_Simplify is

   type Op is (Const, Var, Add, Mul, Neg, Not_Op, And_Op, Or_Op);
   subtype Binary is Op range Add .. Or_Op
     with Static_Predicate => Binary in Add | Mul | And_Op | Or_Op;

   type Term (K : Op := Const) is record
      case K is
         when Const  => Value : Integer;
         when Var    => Name : Character;
         when Neg | Not_Op => Arg : null or Term;
         when Add | Mul | And_Op | Or_Op => Left, Right : null or Term;
      end case;
   end record;

   subtype T is null or Term;

   function C (V : Integer) return Term is (Term'(Const, V));
   function V (N : Character) return Term is (Term'(Var, N));
   function Bin (K : Binary; L, R : Term) return Term is
     (case K is
         when Add    => Term'(Add, L, R),
         when Mul    => Term'(Mul, L, R),
         when And_Op => Term'(And_Op, L, R),
         when Or_Op  => Term'(Or_Op, L, R));

   function Is_Const (X : T; Val : Integer) return Boolean is
     (X /= null and then X.K = Const and then X.Value = Val);

   function Image (X : T) return String is
   begin
      if X = null then
         return "_";
      end if;
      case X.K is
         when Const  => return Integer'Image (X.Value);
         when Var    => return " " & X.Name;
         when Neg    => return " -(" & Image (X.Arg) & ")";
         when Not_Op => return " ~(" & Image (X.Arg) & ")";
         when Add    => return " (" & Image (X.Left) & " +" & Image (X.Right) & ")";
         when Mul    => return " (" & Image (X.Left) & " *" & Image (X.Right) & ")";
         when And_Op => return " (" & Image (X.Left) & " &" & Image (X.Right) & ")";
         when Or_Op  => return " (" & Image (X.Left) & " |" & Image (X.Right) & ")";
      end case;
   end Image;

   function Size (X : T) return Natural is
     (if X = null then 0
      else (case X.K is
               when Const | Var => 1,
               when Neg | Not_Op => 1 + Size (X.Arg),
               when others => 1 + Size (X.Left) + Size (X.Right)));

   Rewrites : Natural := 0;

   --  With X : in out Term (not optional), Is_Const (X.Right, ..) is
   --  rejected (W5) and X := X.Left raises Program_Error (false positive,
   --  see repro/b_self_nonopt.adb): X is declared optional here.
   procedure Step (X : in out T) is
   begin
      case X.K is
         when Const | Var =>
            null;
         when Neg | Not_Op =>
            Step (X.Arg);
            if X.Arg.K = Const then
               X := C (if X.K = Neg then -X.Arg.Value
                       else (if X.Arg.Value = 0 then 1 else 0));
               Rewrites := Rewrites + 1;
            elsif X.Arg.K = X.K then
               --  double negation
               X := X.Arg.Arg;
               Rewrites := Rewrites + 1;
            elsif X.K = Not_Op and then X.Arg.K in And_Op | Or_Op then
               --  De Morgan
               X := Bin ((if X.Arg.K = And_Op then Or_Op else And_Op),
                         Term'(Not_Op, X.Arg.Left), Term'(Not_Op, X.Arg.Right));
               Rewrites := Rewrites + 1;
            end if;
         when Add | Mul | And_Op | Or_Op =>
            Step (X.Left);
            Step (X.Right);
            if X.Left.K = Const and then X.Right.K = Const then
               X := C (case X.K is
                          when Add => X.Left.Value + X.Right.Value,
                          when Mul => X.Left.Value * X.Right.Value,
                          when And_Op => (if X.Left.Value /= 0 and then X.Right.Value /= 0 then 1 else 0),
                          when others => (if X.Left.Value /= 0 or else X.Right.Value /= 0 then 1 else 0));
               Rewrites := Rewrites + 1;
            elsif X.Left.K = Const then
               --  normalise: constant to the right (swap via temporaries)
               declare
                  Tmp : constant T := X.Left;
               begin
                  X.Left := X.Right;
                  X.Right := Tmp;
               end;
               Rewrites := Rewrites + 1;
            elsif (X.K in Add | Or_Op and then Is_Const (X.Right, 0))
              or else (X.K in Mul | And_Op and then Is_Const (X.Right, 1))
            then
               X := X.Left;
               Rewrites := Rewrites + 1;
            elsif (X.K = Mul and then Is_Const (X.Right, 0))
              or else (X.K = And_Op and then Is_Const (X.Right, 0))
            then
               X := C (0);
               Rewrites := Rewrites + 1;
            elsif X.K = Or_Op and then X.Right.K = Const then
               X := C (1);
               Rewrites := Rewrites + 1;
            elsif X.K = Add and then X.Left.K = Add
              and then X.Right.K = Const and then X.Left.Right.K = Const
            then
               --  (a + c1) + c2  =>  a + (c1 + c2)
               X.Left.Right := C (X.Left.Right.Value + X.Right.Value);
               X := X.Left;
               Rewrites := Rewrites + 1;
            end if;
      end case;
   end Step;

   function Simplify (X : Term) return Term is
      R      : T := X;
      Before : Natural;
   begin
      loop
         Before := Rewrites;
         Step (R);
         exit when Rewrites = Before;
      end loop;
      return R;
   end Simplify;

   function Eval (X : Term; A, B : Integer) return Integer is
     (case X.K is
         when Const  => X.Value,
         when Var    => (if X.Name = 'a' then A else B),
         when Neg    => -Eval (X.Arg, A, B),
         when Not_Op => (if Eval (X.Arg, A, B) = 0 then 1 else 0),
         when Add    => Eval (X.Left, A, B) + Eval (X.Right, A, B),
         when Mul    => Eval (X.Left, A, B) * Eval (X.Right, A, B),
         when And_Op => (if Eval (X.Left, A, B) /= 0 and then Eval (X.Right, A, B) /= 0 then 1 else 0),
         when Or_Op  => (if Eval (X.Left, A, B) /= 0 or else Eval (X.Right, A, B) /= 0 then 1 else 0));

   procedure Check (Title : String; X : Term) is
      S  : Term := X;
      Ok : Boolean;
   begin
      S := Simplify (S);
      Ok := (for all A in 0 .. 1 =>
               (for all B in 0 .. 1 => Eval (S, A, B) = Eval (X, A, B)));
      Put_Line (Title & ":" & Image (X) & "  ==>" & Image (S)
                & "  size" & Size (X)'Image & " ->" & Size (S)'Image
                & " equivalent " & Ok'Image);
   end Check;

   E1, E2 : T;
begin
   Check ("e1", Bin (Add, Bin (Mul, C (1), V ('a')), C (0)));
   Check ("e2", Bin (Add, Bin (Add, V ('a'), C (2)), C (3)));
   Check ("e3", Term'(Neg, Term'(Neg, Bin (Mul, C (2), C (3)))));
   Check ("e4", Term'(Not_Op, Bin (And_Op, V ('a'), Term'(Not_Op, V ('b')))));
   Check ("e5", Bin (Or_Op, Bin (And_Op, V ('a'), C (0)), Bin (Mul, V ('b'), C (1))));
   Check ("e6", Bin (Mul, Bin (Add, C (0), V ('b')), Bin (Add, C (4), C (-4))));

   --  in-place rewriting of parts of an existing term
   E1 := Bin (Add, Bin (Mul, V ('a'), C (1)), Bin (Add, C (5), C (0)));
   E1.Left := Simplify (E1.Left);
   Put_Line ("left simplified:" & Image (E1));
   E1.Right := Simplify (E1.Right);
   Put_Line ("right simplified:" & Image (E1));
   E1 := Simplify (E1);
   Put_Line ("whole simplified:" & Image (E1));
   E2 := Bin (Mul, E1, E1);
   E1 := null;
   E2.Right := Bin (Add, E2.Right, C (0));
   E2 := Simplify (E2);
   Put_Line ("e2:" & Image (E2) & " at a=3:" & Eval (E2, 3, 0)'Image);
   if E2.K = Mul then
      E2 := E2.Left;
   end if;
   Put_Line ("e2 left:" & Image (E2));
   Put_Line ("rewrites" & Rewrites'Image);
end Opt_Corpus2_D35_Simplify;

--  No VALGRIND: valgrind reports "Conditional jump or move depends on uninitialised
--  value(s)" in the size function of a discriminated record at -O0
--  (tools/review7/c/repro/b_uninit_discr.adb) and 1080 bytes in 62
--  blocks definitely/indirectly lost at -O0 and -O2, with -gnatp as well;
--  unrelated to the interference check.

--  TEST: run -gnatX0
--  OUTPUT: e1: ( ( 1 * a) + 0)  ==> a  size 5 -> 1 equivalent TRUE
--  OUTPUT: e2: ( ( a + 2) + 3)  ==> ( a + 5)  size 5 -> 3 equivalent TRUE
--  OUTPUT: e3: -( -( ( 2 * 3)))  ==> 6  size 5 -> 1 equivalent TRUE
--  OUTPUT: e4: ~( ( a & ~( b)))  ==> ( ~( a) | b)  size 5 -> 4 equivalent TRUE
--  OUTPUT: e5: ( ( a & 0) | ( b * 1))  ==> b  size 7 -> 1 equivalent TRUE
--  OUTPUT: e6: ( ( 0 + b) * ( 4 +-4))  ==> 0  size 7 -> 1 equivalent TRUE
--  OUTPUT: left simplified: ( a + ( 5 + 0))
--  OUTPUT: right simplified: ( a + 5)
--  OUTPUT: whole simplified: ( a + 5)
--  OUTPUT: e2: ( ( a + 5) * ( a + 5)) at a=3: 64
--  OUTPUT: e2 left: ( a + 5)
--  OUTPUT: rewrites 19

--  TEST: run -gnatX0 -O2
--  OUTPUT: e1: ( ( 1 * a) + 0)  ==> a  size 5 -> 1 equivalent TRUE
--  OUTPUT: e2: ( ( a + 2) + 3)  ==> ( a + 5)  size 5 -> 3 equivalent TRUE
--  OUTPUT: e3: -( -( ( 2 * 3)))  ==> 6  size 5 -> 1 equivalent TRUE
--  OUTPUT: e4: ~( ( a & ~( b)))  ==> ( ~( a) | b)  size 5 -> 4 equivalent TRUE
--  OUTPUT: e5: ( ( a & 0) | ( b * 1))  ==> b  size 7 -> 1 equivalent TRUE
--  OUTPUT: e6: ( ( 0 + b) * ( 4 +-4))  ==> 0  size 7 -> 1 equivalent TRUE
--  OUTPUT: left simplified: ( a + ( 5 + 0))
--  OUTPUT: right simplified: ( a + 5)
--  OUTPUT: whole simplified: ( a + 5)
--  OUTPUT: e2: ( ( a + 5) * ( a + 5)) at a=3: 64
--  OUTPUT: e2 left: ( a + 5)
--  OUTPUT: rewrites 19

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: e1: ( ( 1 * a) + 0)  ==> a  size 5 -> 1 equivalent TRUE
--  OUTPUT: e2: ( ( a + 2) + 3)  ==> ( a + 5)  size 5 -> 3 equivalent TRUE
--  OUTPUT: e3: -( -( ( 2 * 3)))  ==> 6  size 5 -> 1 equivalent TRUE
--  OUTPUT: e4: ~( ( a & ~( b)))  ==> ( ~( a) | b)  size 5 -> 4 equivalent TRUE
--  OUTPUT: e5: ( ( a & 0) | ( b * 1))  ==> b  size 7 -> 1 equivalent TRUE
--  OUTPUT: e6: ( ( 0 + b) * ( 4 +-4))  ==> 0  size 7 -> 1 equivalent TRUE
--  OUTPUT: left simplified: ( a + ( 5 + 0))
--  OUTPUT: right simplified: ( a + 5)
--  OUTPUT: whole simplified: ( a + 5)
--  OUTPUT: e2: ( ( a + 5) * ( a + 5)) at a=3: 64
--  OUTPUT: e2 left: ( a + 5)
--  OUTPUT: rewrites 19

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: e1: ( ( 1 * a) + 0)  ==> a  size 5 -> 1 equivalent TRUE
--  OUTPUT: e2: ( ( a + 2) + 3)  ==> ( a + 5)  size 5 -> 3 equivalent TRUE
--  OUTPUT: e3: -( -( ( 2 * 3)))  ==> 6  size 5 -> 1 equivalent TRUE
--  OUTPUT: e4: ~( ( a & ~( b)))  ==> ( ~( a) | b)  size 5 -> 4 equivalent TRUE
--  OUTPUT: e5: ( ( a & 0) | ( b * 1))  ==> b  size 7 -> 1 equivalent TRUE
--  OUTPUT: e6: ( ( 0 + b) * ( 4 +-4))  ==> 0  size 7 -> 1 equivalent TRUE
--  OUTPUT: left simplified: ( a + ( 5 + 0))
--  OUTPUT: right simplified: ( a + 5)
--  OUTPUT: whole simplified: ( a + 5)
--  OUTPUT: e2: ( ( a + 5) * ( a + 5)) at a=3: 64
--  OUTPUT: e2 left: ( a + 5)
--  OUTPUT: rewrites 19
