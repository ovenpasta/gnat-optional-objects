--  Review 8 corpus program (tools/review8/c/src/e31_poly.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Polynomial arithmetic with integer coefficients on optional term
--  lists sorted by decreasing exponent: parsing from a compact notation,
--  addition by recursive merge, multiplication, in-place negation,
--  differentiation and normalisation (dropping zero terms), evaluation,
--  composition, long division by a monic divisor, and powers.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E31_Poly is

   type Term is record
      Coef : Integer;
      Exp  : Natural;
      Next : null or Term;
   end record;
   subtype Poly is null or Term;

   function Img (I : Integer) return String is
      S : constant String := I'Image;
   begin
      return (if I < 0 then S else S (S'First + 1 .. S'Last));
   end Img;

   function Image (P : Poly) return String is
      function Rest (T : Poly; First : Boolean) return String is
      begin
         if T = null then
            return "";
         end if;
         declare
            Sign : constant String :=
              (if T.Coef < 0 then (if First then "-" else " - ")
               elsif First then "" else " + ");
            A    : constant Natural := abs T.Coef;
            C    : constant String :=
              (if A = 1 and then T.Exp > 0 then "" else Img (A));
            X    : constant String :=
              (if T.Exp = 0 then "" elsif T.Exp = 1 then "x"
               else "x^" & Img (T.Exp));
         begin
            return Sign & C & X & Rest (T.Next, False);
         end;
      end Rest;
   begin
      return (if P = null then "0" else Rest (P, True));
   end Image;

   --  Add a single term in place, keeping the order and merging equal
   --  exponents; zero results are removed.
   procedure Add_Term (P : in out Poly; C : Integer; E : Natural) is
   begin
      if C = 0 then
         return;
      elsif P = null or else E > P.Exp then
         P := Term'(Coef => C, Exp => E, Next => P);
      elsif E = P.Exp then
         P.Coef := P.Coef + C;
         if P.Coef = 0 then
            P := P.Next;
         end if;
      else
         Add_Term (P.Next, C, E);
      end if;
   end Add_Term;

   function Parse (S : String) return Poly is
      --  terms like "3x^2-x+5"
      P   : Poly;
      I   : Positive := S'First;
   begin
      while I <= S'Last loop
         declare
            Sign : Integer := 1;
            C    : Integer := -1;
            E    : Natural := 0;
         begin
            if S (I) in '+' | '-' then
               Sign := (if S (I) = '-' then -1 else 1);
               I := I + 1;
            end if;
            while I <= S'Last and then S (I) in '0' .. '9' loop
               C := (if C < 0 then 0 else C) * 10
                 + Character'Pos (S (I)) - Character'Pos ('0');
               I := I + 1;
            end loop;
            if I <= S'Last and then S (I) = 'x' then
               I := I + 1;
               E := 1;
               if I <= S'Last and then S (I) = '^' then
                  I := I + 1;
                  E := 0;
                  while I <= S'Last and then S (I) in '0' .. '9' loop
                     E := E * 10 + Character'Pos (S (I)) - Character'Pos ('0');
                     I := I + 1;
                  end loop;
               end if;
            end if;
            Add_Term (P, Sign * (if C < 0 then 1 else C), E);
         end;
      end loop;
      return P;
   end Parse;

   function "+" (A, B : Poly) return Poly is
   begin
      if A = null then
         return B;
      elsif B = null then
         return A;
      elsif A.Exp > B.Exp then
         return Term'(A.Coef, A.Exp, A.Next + B);
      elsif B.Exp > A.Exp then
         return Term'(B.Coef, B.Exp, A + B.Next);
      elsif A.Coef + B.Coef = 0 then
         return A.Next + B.Next;
      else
         return Term'(A.Coef + B.Coef, A.Exp, A.Next + B.Next);
      end if;
   end "+";

   procedure Negate (P : in out Poly) is
   begin
      if P /= null then
         P.Coef := -P.Coef;
         Negate (P.Next);
      end if;
   end Negate;

   function "-" (A, B : Poly) return Poly is
      NB : Poly := B;
   begin
      Negate (NB);
      return A + NB;
   end "-";

   function "*" (A, B : Poly) return Poly is
      R  : Poly;
      TA : Poly := A;
   begin
      while TA /= null loop
         declare
            TB : Poly := B;
         begin
            while TB /= null loop
               Add_Term (R, TA.Coef * TB.Coef, TA.Exp + TB.Exp);
               TB := TB.Next;
            end loop;
         end;
         TA := TA.Next;
      end loop;
      return R;
   end "*";

   procedure Differentiate (P : in out Poly) is
   begin
      if P /= null then
         if P.Exp = 0 then
            P := P.Next;       --  constant term vanishes (it is the last)
         else
            P.Coef := P.Coef * P.Exp;
            P.Exp := P.Exp - 1;
            Differentiate (P.Next);
         end if;
      end if;
   end Differentiate;

   function Eval (P : Poly; X : Integer) return Integer is
      --  Horner over the sparse list
      Acc : Integer := 0;
      Cur : Poly := P;
      Last_Exp : Natural;
   begin
      if P = null then
         return 0;
      end if;
      Last_Exp := P.Exp;
      while Cur /= null loop
         for I in 1 .. Last_Exp - Cur.Exp loop
            Acc := Acc * X;
         end loop;
         Acc := Acc + Cur.Coef;
         Last_Exp := Cur.Exp;
         Cur := Cur.Next;
      end loop;
      for I in 1 .. Last_Exp loop
         Acc := Acc * X;
      end loop;
      return Acc;
   end Eval;

   function Power (P : Poly; N : Natural) return Poly is
      R : Poly := Term'(1, 0, null);
   begin
      for I in 1 .. N loop
         R := R * P;
      end loop;
      return R;
   end Power;

   function Compose (F, G : Poly) return Poly is
      --  F (G (x))
      R   : Poly;
      Cur : Poly := F;
   begin
      while Cur /= null loop
         R := R + Poly'(Term'(Cur.Coef, 0, null)) * Power (G, Cur.Exp);
         Cur := Cur.Next;
      end loop;
      return R;
   end Compose;

   procedure Divide (N, D : Poly; Q, R : out Poly) is
   begin
      if D = null or else D.Coef /= 1 then
         raise Constraint_Error with "divisor must be monic";
      end if;
      Q := null;
      R := N;
      while R /= null and then R.Exp >= D.Exp loop
         declare
            T : constant Poly := Term'(R.Coef, R.Exp - D.Exp, null);
         begin
            Add_Term (Q, T.Coef, T.Exp);
            R := R - T * D;
         end;
      end loop;
   end Divide;

   function Degree (P : Poly) return Integer is
     (if P = null then -1 else P.Exp);

   function Terms (P : Poly) return Natural is
     (if P = null then 0 else 1 + Terms (P.Next));

   P1 : constant Poly := Parse ("3x^2-x+5");
   P2 : constant Poly := Parse ("x^3+x-5+2x^2");
   P3 : Poly;
   Q, R : Poly;
begin
   Put_Line ("p1 = " & Image (P1));
   Put_Line ("p2 = " & Image (P2));
   Put_Line ("p1 + p2 = " & Image (P1 + P2));
   Put_Line ("p1 - p2 = " & Image (P1 - P2));
   Put_Line ("p1 - p1 = " & Image (P1 - P1));
   Put_Line ("p1 * p2 = " & Image (P1 * P2));
   P3 := P1 * P2;
   Put_Line ("degree" & Degree (P3)'Image & ", terms" & Terms (P3)'Image);
   for X in -2 .. 2 loop
      Put_Line ("  p3(" & Img (X) & ") =" & Eval (P3, X)'Image
                & " check" & Integer'Image (Eval (P1, X) * Eval (P2, X)));
   end loop;
   Differentiate (P3);
   Put_Line ("p3' = " & Image (P3));
   Differentiate (P3);
   Differentiate (P3);
   Put_Line ("p3''' = " & Image (P3));
   for I in 1 .. 4 loop
      Differentiate (P3);
   end loop;
   Put_Line ("p3^(7) = " & Image (P3));
   Put_Line ("(x+1)^5 = " & Image (Power (Parse ("x+1"), 5)));
   Put_Line ("(x-1)^4 = " & Image (Power (Parse ("x-1"), 4)));
   Put_Line ("p1(p2) = " & Image (Compose (P1, P2)));
   Put_Line ("p1(p2)(2) =" & Eval (Compose (P1, P2), 2)'Image
             & " check" & Eval (P1, Eval (P2, 2))'Image);

   Divide (Power (Parse ("x+1"), 5) + Parse ("7"), Parse ("x^2+2x+1"), Q, R);
   Put_Line ("((x+1)^5 + 7) / (x+1)^2: q = " & Image (Q) & ", r = " & Image (R));
   Divide (P1 * P2 + Parse ("x"), P2, Q, R);
   Put_Line ("(p1 p2 + x) / p2: q = " & Image (Q) & ", r = " & Image (R));
   begin
      Divide (P1, P1, Q, R);
   exception
      when Constraint_Error =>
         Put_Line ("division by non-monic rejected");
   end;
   declare
      Acc : Poly;
   begin
      for K in 1 .. 6 loop
         Add_Term (Acc, (if K mod 2 = 0 then -K else K), K mod 4);
      end loop;
      Put_Line ("accumulated: " & Image (Acc));
      Negate (Acc);
      Put_Line ("negated: " & Image (Acc) & " equal to -acc: "
                & Boolean'Image (Acc = null - (null - Acc)));
   end;
end Opt_Corpus3_E31_Poly;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: p1 = 3x^2 - x + 5
--  OUTPUT: p2 = x^3 + 2x^2 + x - 5
--  OUTPUT: p1 + p2 = x^3 + 5x^2
--  OUTPUT: p1 - p2 = -x^3 + x^2 - 2x + 10
--  OUTPUT: p1 - p1 = 0
--  OUTPUT: p1 * p2 = 3x^5 + 5x^4 + 6x^3 - 6x^2 + 10x - 25
--  OUTPUT: degree 5, terms 6
--  OUTPUT:   p3(-2) =-133 check-133
--  OUTPUT:   p3(-1) =-45 check-45
--  OUTPUT:   p3(0) =-25 check-25
--  OUTPUT:   p3(1) =-7 check-7
--  OUTPUT:   p3(2) = 195 check 195
--  OUTPUT: p3' = 15x^4 + 20x^3 + 18x^2 - 12x + 10
--  OUTPUT: p3''' = 180x^2 + 120x + 36
--  OUTPUT: p3^(7) = 0
--  OUTPUT: (x+1)^5 = x^5 + 5x^4 + 10x^3 + 10x^2 + 5x + 1
--  OUTPUT: (x-1)^4 = x^4 - 4x^3 + 6x^2 - 4x + 1
--  OUTPUT: p1(p2) = 3x^6 + 12x^5 + 18x^4 - 19x^3 - 59x^2 - 31x + 85
--  OUTPUT: p1(p2)(2) = 499 check 499
--  OUTPUT: ((x+1)^5 + 7) / (x+1)^2: q = x^3 + 3x^2 + 3x + 1, r = 7
--  OUTPUT: (p1 p2 + x) / p2: q = 3x^2 - x + 5, r = x
--  OUTPUT: division by non-monic rejected
--  OUTPUT: accumulated: 3x^3 - 8x^2 + 6x - 4
--  OUTPUT: negated: -3x^3 + 8x^2 - 6x + 4 equal to -acc: TRUE

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: p1 = 3x^2 - x + 5
--  OUTPUT: p2 = x^3 + 2x^2 + x - 5
--  OUTPUT: p1 + p2 = x^3 + 5x^2
--  OUTPUT: p1 - p2 = -x^3 + x^2 - 2x + 10
--  OUTPUT: p1 - p1 = 0
--  OUTPUT: p1 * p2 = 3x^5 + 5x^4 + 6x^3 - 6x^2 + 10x - 25
--  OUTPUT: degree 5, terms 6
--  OUTPUT:   p3(-2) =-133 check-133
--  OUTPUT:   p3(-1) =-45 check-45
--  OUTPUT:   p3(0) =-25 check-25
--  OUTPUT:   p3(1) =-7 check-7
--  OUTPUT:   p3(2) = 195 check 195
--  OUTPUT: p3' = 15x^4 + 20x^3 + 18x^2 - 12x + 10
--  OUTPUT: p3''' = 180x^2 + 120x + 36
--  OUTPUT: p3^(7) = 0
--  OUTPUT: (x+1)^5 = x^5 + 5x^4 + 10x^3 + 10x^2 + 5x + 1
--  OUTPUT: (x-1)^4 = x^4 - 4x^3 + 6x^2 - 4x + 1
--  OUTPUT: p1(p2) = 3x^6 + 12x^5 + 18x^4 - 19x^3 - 59x^2 - 31x + 85
--  OUTPUT: p1(p2)(2) = 499 check 499
--  OUTPUT: ((x+1)^5 + 7) / (x+1)^2: q = x^3 + 3x^2 + 3x + 1, r = 7
--  OUTPUT: (p1 p2 + x) / p2: q = 3x^2 - x + 5, r = x
--  OUTPUT: division by non-monic rejected
--  OUTPUT: accumulated: 3x^3 - 8x^2 + 6x - 4
--  OUTPUT: negated: -3x^3 + 8x^2 - 6x + 4 equal to -acc: TRUE
