--  Corpus 2 (tools/review7/c/src/d37_poly.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Polynomials as optional term lists sorted by decreasing exponent:
--  addition by merging, negation/subtraction, multiplication by
--  accumulating term products, derivative, evaluation (Horner over the
--  sparse list), in-place normalisation removing zero terms through an in
--  out parameter, composition and a small exact division by (x - a).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D37_Poly is

   type Term is record
      Coef : Integer;
      Exp  : Natural;
      Next : null or Term;
   end record;

   subtype Poly is null or Term;

   function Mono (C : Integer; E : Natural) return Poly is
     (if C = 0 then null else Term'(C, E, null));

   function Add (A, B : Poly) return Poly is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      elsif A.Exp > B.Exp then
         return Term'(A.Coef, A.Exp, Add (A.Next, B));
      elsif A.Exp < B.Exp then
         return Term'(B.Coef, B.Exp, Add (A, B.Next));
      elsif A.Coef + B.Coef = 0 then
         return Add (A.Next, B.Next);
      else
         return Term'(A.Coef + B.Coef, A.Exp, Add (A.Next, B.Next));
      end if;
   end Add;

   function Scale (A : Poly; C : Integer; E : Natural) return Poly is
     (if A = null or else C = 0 then null
      else Term'(A.Coef * C, A.Exp + E, Scale (A.Next, C, E)));

   function Neg (A : Poly) return Poly is (Scale (A, -1, 0));

   function Sub (A, B : Poly) return Poly is (Add (A, Neg (B)));

   function Mul (A, B : Poly) return Poly is
      R   : Poly;
      Cur : Poly := A;
   begin
      while Cur /= null loop
         R := Add (R, Scale (B, Cur.Coef, Cur.Exp));
         Cur := Cur.Next;
      end loop;
      return R;
   end Mul;

   function Derive (A : Poly) return Poly is
     (if A = null then null
      elsif A.Exp = 0 then Derive (A.Next)
      else Term'(A.Coef * A.Exp, A.Exp - 1, Derive (A.Next)));

   function Eval (A : Poly; X : Integer) return Long_Long_Integer is
      R   : Long_Long_Integer := 0;
      Cur : Poly := A;
      E   : Natural := (if A = null then 0 else A.Exp);
   begin
      while E > 0 or else Cur /= null loop
         if Cur /= null and then Cur.Exp = E then
            R := R + Long_Long_Integer (Cur.Coef);
            Cur := Cur.Next;
         end if;
         exit when E = 0;
         R := R * Long_Long_Integer (X);
         E := E - 1;
      end loop;
      return R;
   end Eval;

   function Image (A : Poly) return String is
     (if A = null then "0"
      else (if A.Coef < 0 then " -" else " +")
           & Integer'Image (abs A.Coef)
           & (if A.Exp = 0 then "" elsif A.Exp = 1 then "x" else "x^" & A.Exp'Image)
           & (if A.Next = null then "" else Image (A.Next)));

   --  Unnormalised input (not sorted, duplicate exponents, zero terms)
   --  is normalised in place: sort by insertion, merge equal exponents,
   --  drop zero coefficients.
   procedure Normalise (A : in out Poly) is
      Sorted : Poly;
      procedure Insert (L : in out Poly; C : Integer; E : Natural) is
      begin
         if L = null or else L.Exp < E then
            L := Term'(C, E, L);
         elsif L.Exp = E then
            L.Coef := L.Coef + C;
            if L.Coef = 0 then
               L := L.Next;
            end if;
         else
            Insert (L.Next, C, E);
         end if;
      end Insert;
   begin
      while A /= null loop
         if A.Coef /= 0 then
            Insert (Sorted, A.Coef, A.Exp);
         end if;
         A := A.Next;
      end loop;
      A := Sorted;
   end Normalise;

   function Compose (A, B : Poly) return Poly is
      --  A (B (x)) by Horner on the dense exponents
      R   : Poly;
      Cur : Poly := A;
      E   : Integer := (if A = null then -1 else A.Exp);
   begin
      while E >= 0 loop
         R := Mul (R, B);
         if Cur /= null and then Cur.Exp = E then
            R := Add (R, Mono (Cur.Coef, 0));
            Cur := Cur.Next;
         end if;
         E := E - 1;
      end loop;
      return R;
   end Compose;

   --  Synthetic division by (x - a); Rem receives the remainder
   procedure Divide (A : Poly; Root : Integer; Q : out Poly; Rem_V : out Long_Long_Integer) is
      Carry : Long_Long_Integer := 0;
      Cur   : Poly := A;
      E     : Integer := (if A = null then -1 else A.Exp);
   begin
      Q := null;
      while E >= 0 loop
         if Cur /= null and then Cur.Exp = E then
            Carry := Carry + Long_Long_Integer (Cur.Coef);
            Cur := Cur.Next;
         end if;
         if E > 0 then
            Q := Add (Q, Mono (Integer (Carry), E - 1));
         end if;
         Rem_V := Carry;
         Carry := Carry * Long_Long_Integer (Root);
         E := E - 1;
      end loop;
   end Divide;

   P, Q, R, Raw : Poly;
   Rem_V        : Long_Long_Integer;
   X_Minus_1    : constant Poly := Add (Mono (1, 1), Mono (-1, 0));
begin
   P := Add (Add (Mono (3, 4), Mono (-2, 2)), Add (Mono (5, 1), Mono (7, 0)));
   Q := Add (Mono (1, 2), Mono (-1, 0));
   Put_Line ("P =" & Image (P));
   Put_Line ("Q =" & Image (Q));
   Put_Line ("P+Q =" & Image (Add (P, Q)));
   Put_Line ("P-P =" & Image (Sub (P, P)));
   R := Mul (P, Q);
   Put_Line ("P*Q =" & Image (R));
   Put_Line ("(P*Q)' =" & Image (Derive (R)));
   Put_Line ("P(2) =" & Eval (P, 2)'Image & " Q(2) =" & Eval (Q, 2)'Image
             & " PQ(2) =" & Eval (R, 2)'Image);
   Put_Line ("check product " & Boolean'Image (Eval (R, 3) = Eval (P, 3) * Eval (Q, 3)));

   Raw := Term'(2, 1, Term'(0, 5, Term'(3, 3, Term'(-2, 1, Term'(4, 0, Term'(1, 3, null))))));
   Normalise (Raw);
   Put_Line ("normalised =" & Image (Raw));

   R := Compose (Q, X_Minus_1);
   Put_Line ("Q(x-1) =" & Image (R));
   R := Mul (X_Minus_1, Mul (X_Minus_1, X_Minus_1));
   Put_Line ("(x-1)^3 =" & Image (R));
   Divide (R, 1, Q, Rem_V);
   Put_Line ("(x-1)^3 / (x-1) =" & Image (Q) & " rem" & Rem_V'Image);
   Divide (P, 2, Q, Rem_V);
   Put_Line ("P / (x-2) =" & Image (Q) & " rem" & Rem_V'Image
             & " (P(2) =" & Eval (P, 2)'Image & ")");

   --  Repeated squaring keeps reusing the same variable
   R := X_Minus_1;
   for I in 1 .. 4 loop
      R := Mul (R, R);
   end loop;
   Put_Line ("(x-1)^16 at 2 =" & Eval (R, 2)'Image & " at 3 =" & Eval (R, 3)'Image
             & " leading" & R.Coef'Image & "x^" & R.Exp'Image);
   R.Next.Next := null;
   Put_Line ("truncated =" & Image (R));
   P := null; Q := null; R := null; Raw := null;
end Opt_Corpus2_D37_Poly;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: P = + 3x^ 4 - 2x^ 2 + 5x + 7
--  OUTPUT: Q = + 1x^ 2 - 1
--  OUTPUT: P+Q = + 3x^ 4 - 1x^ 2 + 5x + 6
--  OUTPUT: P-P =0
--  OUTPUT: P*Q = + 3x^ 6 - 5x^ 4 + 5x^ 3 + 9x^ 2 - 5x - 7
--  OUTPUT: (P*Q)' = + 18x^ 5 - 20x^ 3 + 15x^ 2 + 18x - 5
--  OUTPUT: P(2) = 57 Q(2) = 3 PQ(2) = 171
--  OUTPUT: check product TRUE
--  OUTPUT: normalised = + 4x^ 3 + 4
--  OUTPUT: Q(x-1) = + 1x^ 2 - 2x
--  OUTPUT: (x-1)^3 = + 1x^ 3 - 3x^ 2 + 3x - 1
--  OUTPUT: (x-1)^3 / (x-1) = + 1x^ 2 - 2x + 1 rem 0
--  OUTPUT: P / (x-2) = + 3x^ 3 + 6x^ 2 + 10x + 25 rem 57 (P(2) = 57)
--  OUTPUT: (x-1)^16 at 2 = 1 at 3 = 65536 leading 1x^ 16
--  OUTPUT: truncated = + 1x^ 16 - 16x^ 15

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: P = + 3x^ 4 - 2x^ 2 + 5x + 7
--  OUTPUT: Q = + 1x^ 2 - 1
--  OUTPUT: P+Q = + 3x^ 4 - 1x^ 2 + 5x + 6
--  OUTPUT: P-P =0
--  OUTPUT: P*Q = + 3x^ 6 - 5x^ 4 + 5x^ 3 + 9x^ 2 - 5x - 7
--  OUTPUT: (P*Q)' = + 18x^ 5 - 20x^ 3 + 15x^ 2 + 18x - 5
--  OUTPUT: P(2) = 57 Q(2) = 3 PQ(2) = 171
--  OUTPUT: check product TRUE
--  OUTPUT: normalised = + 4x^ 3 + 4
--  OUTPUT: Q(x-1) = + 1x^ 2 - 2x
--  OUTPUT: (x-1)^3 = + 1x^ 3 - 3x^ 2 + 3x - 1
--  OUTPUT: (x-1)^3 / (x-1) = + 1x^ 2 - 2x + 1 rem 0
--  OUTPUT: P / (x-2) = + 3x^ 3 + 6x^ 2 + 10x + 25 rem 57 (P(2) = 57)
--  OUTPUT: (x-1)^16 at 2 = 1 at 3 = 65536 leading 1x^ 16
--  OUTPUT: truncated = + 1x^ 16 - 16x^ 15

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: P = + 3x^ 4 - 2x^ 2 + 5x + 7
--  OUTPUT: Q = + 1x^ 2 - 1
--  OUTPUT: P+Q = + 3x^ 4 - 1x^ 2 + 5x + 6
--  OUTPUT: P-P =0
--  OUTPUT: P*Q = + 3x^ 6 - 5x^ 4 + 5x^ 3 + 9x^ 2 - 5x - 7
--  OUTPUT: (P*Q)' = + 18x^ 5 - 20x^ 3 + 15x^ 2 + 18x - 5
--  OUTPUT: P(2) = 57 Q(2) = 3 PQ(2) = 171
--  OUTPUT: check product TRUE
--  OUTPUT: normalised = + 4x^ 3 + 4
--  OUTPUT: Q(x-1) = + 1x^ 2 - 2x
--  OUTPUT: (x-1)^3 = + 1x^ 3 - 3x^ 2 + 3x - 1
--  OUTPUT: (x-1)^3 / (x-1) = + 1x^ 2 - 2x + 1 rem 0
--  OUTPUT: P / (x-2) = + 3x^ 3 + 6x^ 2 + 10x + 25 rem 57 (P(2) = 57)
--  OUTPUT: (x-1)^16 at 2 = 1 at 3 = 65536 leading 1x^ 16
--  OUTPUT: truncated = + 1x^ 16 - 16x^ 15

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: P = + 3x^ 4 - 2x^ 2 + 5x + 7
--  OUTPUT: Q = + 1x^ 2 - 1
--  OUTPUT: P+Q = + 3x^ 4 - 1x^ 2 + 5x + 6
--  OUTPUT: P-P =0
--  OUTPUT: P*Q = + 3x^ 6 - 5x^ 4 + 5x^ 3 + 9x^ 2 - 5x - 7
--  OUTPUT: (P*Q)' = + 18x^ 5 - 20x^ 3 + 15x^ 2 + 18x - 5
--  OUTPUT: P(2) = 57 Q(2) = 3 PQ(2) = 171
--  OUTPUT: check product TRUE
--  OUTPUT: normalised = + 4x^ 3 + 4
--  OUTPUT: Q(x-1) = + 1x^ 2 - 2x
--  OUTPUT: (x-1)^3 = + 1x^ 3 - 3x^ 2 + 3x - 1
--  OUTPUT: (x-1)^3 / (x-1) = + 1x^ 2 - 2x + 1 rem 0
--  OUTPUT: P / (x-2) = + 3x^ 3 + 6x^ 2 + 10x + 25 rem 57 (P(2) = 57)
--  OUTPUT: (x-1)^16 at 2 = 1 at 3 = 65536 leading 1x^ 16
--  OUTPUT: truncated = + 1x^ 16 - 16x^ 15
