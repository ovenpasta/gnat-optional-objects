--  Corpus 2 (tools/review7/c/src/d38_bignum.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Arbitrary precision natural numbers as optional digit lists (least
--  significant base-10000 limb first): addition, subtraction, comparison,
--  multiplication, small division with remainder, factorial, Fibonacci,
--  power of two and decimal image. Includes in-place accumulation
--  procedures (Add_To (Acc, X)) and trimming of leading zero limbs.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D38_Bignum is

   Base : constant := 10_000;

   type Limb is record
      Digit : Natural range 0 .. Base - 1;
      Next  : null or Limb;          --  more significant limbs
   end record;

   subtype Big is null or Limb;      --  null = zero

   function From (N : Natural) return Big is
     (if N = 0 then null else Limb'(N mod Base, From (N / Base)));

   function Add (A, B : Big; Carry : Natural := 0) return Big is
      S : Natural;
   begin
      if A = null and then B = null then
         return (if Carry = 0 then null else Limb'(Carry, null));
      end if;
      S := Carry + (if A = null then 0 else A.Digit)
                 + (if B = null then 0 else B.Digit);
      return Limb'(S mod Base,
                   Add ((if A = null then null else A.Next),
                        (if B = null then null else B.Next), S / Base));
   end Add;

   procedure Trim (A : in out Big) is
   begin
      if A /= null then
         Trim (A.Next);
         if A.Next = null and then A.Digit = 0 then
            A := null;
         end if;
      end if;
   end Trim;

   --  requires A >= B
   function Sub (A, B : Big) return Big is
      function Go (A, B : Big; Borrow : Natural) return Big is
         D : Integer;
      begin
         if A = null then
            return null;
         end if;
         D := A.Digit - Borrow - (if B = null then 0 else B.Digit);
         return Limb'((if D < 0 then D + Base else D),
                      Go (A.Next, (if B = null then null else B.Next),
                          (if D < 0 then 1 else 0)));
      end Go;
      R : Big := Go (A, B, 0);
   begin
      Trim (R);
      return R;
   end Sub;

   function Length (A : Big) return Natural is
     (if A = null then 0 else 1 + Length (A.Next));

   function Compare (A, B : Big) return Integer is
      LA : constant Natural := Length (A);
      LB : constant Natural := Length (B);
      function Same_Length (A, B : Big) return Integer is
      begin
         if A = null then
            return 0;
         end if;
         declare
            Higher : constant Integer := Same_Length (A.Next, B.Next);
         begin
            return (if Higher /= 0 then Higher
                    elsif A.Digit > B.Digit then 1
                    elsif A.Digit < B.Digit then -1 else 0);
         end;
      end Same_Length;
   begin
      return (if LA /= LB then (if LA > LB then 1 else -1)
              else Same_Length (A, B));
   end Compare;

   function Mul_Small (A : Big; M : Natural; Carry : Natural := 0) return Big is
   begin
      if A = null then
         return (if Carry = 0 then null else From (Carry));
      end if;
      declare
         P : constant Long_Integer :=
           Long_Integer (A.Digit) * Long_Integer (M) + Long_Integer (Carry);
      begin
         return Limb'(Natural (P mod Base),
                      Mul_Small (A.Next, M, Natural (P / Base)));
      end;
   end Mul_Small;

   procedure Add_To (Acc : in out Big; X : Big) is
   begin
      Acc := Add (Acc, X);
   end Add_To;

   function Shift (A : Big) return Big is
     (if A = null then null else Limb'(0, A));

   function Mul (A, B : Big) return Big is
      R   : Big;
      Cur : Big := B;
      Pos : Big := A;
   begin
      while Cur /= null loop
         Add_To (R, Mul_Small (Pos, Cur.Digit));
         Pos := Shift (Pos);
         Cur := Cur.Next;
      end loop;
      Trim (R);
      return R;
   end Mul;

   procedure Div_Small (A : Big; D : Positive; Q : out Big; R : out Natural) is
      --  process from the most significant limb: recursion does it
      procedure Go (A : Big; Q : out Big; Rem_In : out Natural) is
         Upper_Q   : Big;
         Upper_Rem : Natural;
         Cur       : Natural;
      begin
         if A = null then
            Q := null;
            Rem_In := 0;
            return;
         end if;
         Go (A.Next, Upper_Q, Upper_Rem);
         Cur := Upper_Rem * Base + A.Digit;
         Q := Limb'(Cur / D, Upper_Q);
         Rem_In := Cur mod D;
      end Go;
   begin
      Go (A, Q, R);
      Trim (Q);
   end Div_Small;

   function Image (A : Big) return String is
      function Pad4 (N : Natural) return String is
         S : constant String := N'Image;
         Z : constant String := "0000";
      begin
         return Z (1 .. 5 - S'Length) & S (2 .. S'Last);
      end Pad4;
      function Go (A : Big) return String is
        (if A.Next = null then A.Digit'Image (2 .. A.Digit'Image'Last)
         else Go (A.Next) & Pad4 (A.Digit));
   begin
      return (if A = null then "0" else Go (A));
   end Image;

   function Factorial (N : Natural) return Big is
      R : Big := From (1);
   begin
      for I in 2 .. N loop
         R := Mul_Small (R, I);
      end loop;
      return R;
   end Factorial;

   function Digit_Sum (A : Big) return Natural is
      S : constant String := Image (A);
      T : Natural := 0;
   begin
      for C of S loop
         T := T + (Character'Pos (C) - Character'Pos ('0'));
      end loop;
      return T;
   end Digit_Sum;

   F1, F2, Tmp, Q, Two_Pow : Big;
   R : Natural;
begin
   Put_Line ("30! = " & Image (Factorial (30)));
   Put_Line ("digit sum of 100! =" & Digit_Sum (Factorial (100))'Image);
   F1 := From (0);
   F2 := From (1);
   for I in 2 .. 200 loop
      Tmp := Add (F1, F2);
      F1 := F2;
      F2 := Tmp;
   end loop;
   Put_Line ("fib(200) = " & Image (F2));
   Put_Line ("fib(200) - fib(199) = fib(198)? "
             & Boolean'Image (Compare (Sub (F2, F1), Sub (F2, Sub (F2, Sub (F2, F1)))) = 0));
   Two_Pow := From (1);
   for I in 1 .. 128 loop
      Two_Pow := Mul_Small (Two_Pow, 2);
   end loop;
   Put_Line ("2^128 = " & Image (Two_Pow));
   Put_Line ("2^128 squared has" & Image (Mul (Two_Pow, Two_Pow))'Length'Image & " digits");
   Div_Small (Two_Pow, 7, Q, R);
   Put_Line ("2^128 / 7 = " & Image (Q) & " rem" & R'Image);
   Put_Line ("check: " & Boolean'Image (Compare (Add (Mul_Small (Q, 7), From (R)), Two_Pow) = 0));
   Put_Line ("30! - 29*29! = " & Image (Sub (Factorial (30), Mul_Small (Factorial (29), 29))));
   Put_Line ("compare 2^128 vs 30!:" & Compare (Two_Pow, Factorial (30))'Image
             & " vs itself:" & Compare (Two_Pow, Two_Pow)'Image);
   Tmp := Sub (Two_Pow, Two_Pow);
   Put_Line ("x - x = " & Image (Tmp) & " (null: " & Boolean'Image (Tmp = null) & ")");
   Add_To (Two_Pow, Two_Pow);
   --  Add_To (Two_Pow, Two_Pow.Next) is rejected (overlapping actuals)
   Tmp := Two_Pow.Next;
   Add_To (Two_Pow, Tmp);
   Put_Line ("after self adds = " & Image (Two_Pow));
end Opt_Corpus2_D38_Bignum;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: 30! = 265252859812191058636308480000000
--  OUTPUT: digit sum of 100! = 648
--  OUTPUT: fib(200) = 280571172992510140037611932413038677189525
--  OUTPUT: fib(200) - fib(199) = fib(198)? TRUE
--  OUTPUT: 2^128 = 340282366920938463463374607431768211456
--  OUTPUT: 2^128 squared has 78 digits
--  OUTPUT: 2^128 / 7 = 48611766702991209066196372490252601636 rem 4
--  OUTPUT: check: TRUE
--  OUTPUT: 30! - 29*29! = 8841761993739701954543616000000
--  OUTPUT: compare 2^128 vs 30!: 1 vs itself: 0
--  OUTPUT: x - x = 0 (null: TRUE)
--  OUTPUT: after self adds = 680632790315261114619441889785022776554

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: 30! = 265252859812191058636308480000000
--  OUTPUT: digit sum of 100! = 648
--  OUTPUT: fib(200) = 280571172992510140037611932413038677189525
--  OUTPUT: fib(200) - fib(199) = fib(198)? TRUE
--  OUTPUT: 2^128 = 340282366920938463463374607431768211456
--  OUTPUT: 2^128 squared has 78 digits
--  OUTPUT: 2^128 / 7 = 48611766702991209066196372490252601636 rem 4
--  OUTPUT: check: TRUE
--  OUTPUT: 30! - 29*29! = 8841761993739701954543616000000
--  OUTPUT: compare 2^128 vs 30!: 1 vs itself: 0
--  OUTPUT: x - x = 0 (null: TRUE)
--  OUTPUT: after self adds = 680632790315261114619441889785022776554

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: 30! = 265252859812191058636308480000000
--  OUTPUT: digit sum of 100! = 648
--  OUTPUT: fib(200) = 280571172992510140037611932413038677189525
--  OUTPUT: fib(200) - fib(199) = fib(198)? TRUE
--  OUTPUT: 2^128 = 340282366920938463463374607431768211456
--  OUTPUT: 2^128 squared has 78 digits
--  OUTPUT: 2^128 / 7 = 48611766702991209066196372490252601636 rem 4
--  OUTPUT: check: TRUE
--  OUTPUT: 30! - 29*29! = 8841761993739701954543616000000
--  OUTPUT: compare 2^128 vs 30!: 1 vs itself: 0
--  OUTPUT: x - x = 0 (null: TRUE)
--  OUTPUT: after self adds = 680632790315261114619441889785022776554

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: 30! = 265252859812191058636308480000000
--  OUTPUT: digit sum of 100! = 648
--  OUTPUT: fib(200) = 280571172992510140037611932413038677189525
--  OUTPUT: fib(200) - fib(199) = fib(198)? TRUE
--  OUTPUT: 2^128 = 340282366920938463463374607431768211456
--  OUTPUT: 2^128 squared has 78 digits
--  OUTPUT: 2^128 / 7 = 48611766702991209066196372490252601636 rem 4
--  OUTPUT: check: TRUE
--  OUTPUT: 30! - 29*29! = 8841761993739701954543616000000
--  OUTPUT: compare 2^128 vs 30!: 1 vs itself: 0
--  OUTPUT: x - x = 0 (null: TRUE)
--  OUTPUT: after self adds = 680632790315261114619441889785022776554
