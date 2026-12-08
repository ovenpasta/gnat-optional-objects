--  Corpus 2 (tools/review7/c/src/d22_swap_move.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Swapping optionals and moving subtrees: a generic-free Swap procedure on
--  two in out optionals (actuals from different trees, or the two children
--  of one node), moving a subtree from one tree to another, detaching a
--  subtree into a local, "with" functions returning modified copies, and
--  a tournament bracket built from an array of optional trees.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D22_Swap_Move is

   type Node is record
      Name        : Character;
      Score       : Integer;
      Left, Right : null or Node;
   end record;
   subtype Tree is null or Node;

   type Forest is array (Positive range <>) of Tree;

   procedure Swap (A, B : in out Tree) is
      T : constant Tree := A;
   begin
      A := B;
      B := T;
   end Swap;

   function Leaf (C : Character; S : Integer) return Tree is
     (Node'(C, S, null, null));

   function Img (T : Tree) return String is
     (if T = null then "."
      elsif T.Left = null and then T.Right = null then (1 => T.Name)
      else T.Name & "(" & Img (T.Left) & " " & Img (T.Right) & ")");

   function Total (T : Tree) return Integer is
     (if T = null then 0 else T.Score + Total (T.Left) + Total (T.Right));

   function With_Score (T : Tree; S : Integer) return Tree is
      R : Tree := T;
   begin
      R.Score := S;
      return R;
   end With_Score;

   function With_Left (T : Tree; L : Tree) return Tree is
     (Node'(T.Name, T.Score, L, T.Right));

   function Mirror (T : Tree) return Tree is
      R : Tree := T;
   begin
      if R /= null then
         Swap (R.Left, R.Right);
         R.Left := Mirror (R.Left);
         R.Right := Mirror (R.Right);
      end if;
      return R;
   end Mirror;

   --  move: detach the subtree at From and attach it at To
   procedure Move (From, To : in out Tree) is
   begin
      To := From;
      From := null;
   end Move;

   --  find the path to a named node and detach it
   procedure Detach (T : in out Tree; C : Character; Result : out Tree) is
   begin
      Result := null;
      if T = null then
         return;
      elsif T.Name = C then
         Result := T;
         T := null;
      else
         Detach (T.Left, C, Result);
         if Result = null then
            Detach (T.Right, C, Result);
         end if;
      end if;
   end Detach;

   --  a knockout round: winners of adjacent pairs become parents
   function Round (F : Forest) return Forest is
      R : Forest (1 .. (F'Length + 1) / 2);
      J : Positive := F'First;
   begin
      for I in R'Range loop
         if J = F'Last then
            R (I) := F (J);
         else
            declare
               W : constant Tree :=
                 (if F (J).Score >= F (J + 1).Score then F (J) else F (J + 1));
            begin
               R (I) := Node'(W.Name, W.Score + 1, F (J), F (J + 1));
            end;
         end if;
         J := J + 2;
      end loop;
      return R;
   end Round;

   function Champion (F : Forest) return Tree is
     (if F'Length = 1 then F (F'First) else Champion (Round (F)));

   X, Y, Z, Spare : Tree;
   Players : Forest (1 .. 7);
begin
   X := Node'('a', 1, Leaf ('b', 2), Node'('c', 3, Leaf ('d', 4), Leaf ('e', 5)));
   Y := Node'('p', 10, Leaf ('q', 20), null);
   Put_Line ("X=" & Img (X) & " Y=" & Img (Y));

   Swap (X, Y);
   Put_Line ("swapped X=" & Img (X) & " Y=" & Img (Y));
   Swap (X.Left, Y.Right);
   Put_Line ("swap parts X=" & Img (X) & " Y=" & Img (Y));
   Swap (Y.Left, Y.Right);
   Put_Line ("swap children Y=" & Img (Y));
   Swap (Y.Left.Left, X.Right);
   Put_Line ("swap deep X=" & Img (X) & " Y=" & Img (Y));

   Move (Y.Left, Z);
   Put_Line ("moved Z=" & Img (Z) & " Y=" & Img (Y));
   Move (Z.Right, X.Right);
   Put_Line ("moved again X=" & Img (X) & " Z=" & Img (Z));

   Detach (Z, 'd', Spare);
   Put_Line ("detached d: Z=" & Img (Z) & " spare=" & Img (Spare));
   Detach (Z, 'q', Spare);
   Put_Line ("detached q: Z=" & Img (Z) & " spare=" & Img (Spare)
             & " total" & Total (Spare)'Image);

   Y := With_Score (Y, 99);
   X := With_Left (X, Mirror (Y));
   Put_Line ("with: X=" & Img (X) & " total" & Total (X)'Image
             & " Y total" & Total (Y)'Image);
   X.Left.Score := 0;
   Put_Line ("Y unaffected" & Total (Y)'Image);

   Z := Mirror (X);
   Put_Line ("mirror X=" & Img (Z) & " equal twice " & Boolean'Image (Mirror (Z) = X));

   for I in Players'Range loop
      Players (I) := Leaf (Character'Val (Character'Pos ('A') + I - 1),
                           (I * 37) mod 11);
   end loop;
   Z := Champion (Players);
   Put_Line ("champion " & Z.Name & Z.Score'Image & " bracket " & Img (Z));
   Swap (Players (1), Players (7));
   Players (2) := Players (7).Left;
   Put_Line ("players 1/7 " & Players (1).Name & Players (7).Name
             & " 2 null " & Boolean'Image (Players (2) = null));
   X := null; Y := null; Z := null; Spare := null;
   Players := [others => null];
end Opt_Corpus2_D22_Swap_Move;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: X=a(b c(d e)) Y=p(q .)
--  OUTPUT: swapped X=p(q .) Y=a(b c(d e))
--  OUTPUT: swap parts X=p(c(d e) .) Y=a(b q)
--  OUTPUT: swap children Y=a(q b)
--  OUTPUT: swap deep X=p(c(d e) .) Y=a(q b)
--  OUTPUT: moved Z=q Y=a(. b)
--  OUTPUT: moved again X=p(c(d e) .) Z=q
--  OUTPUT: detached d: Z=q spare=.
--  OUTPUT: detached q: Z=. spare=q total 20
--  OUTPUT: with: X=p(a(b .) .) total 111 Y total 101
--  OUTPUT: Y unaffected 101
--  OUTPUT: mirror X=p(. a(. b)) equal twice TRUE
--  OUTPUT: champion E 12 bracket E(B(B(A B) D(C D)) E(E(E F) G))
--  OUTPUT: players 1/7 GA 2 null TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: X=a(b c(d e)) Y=p(q .)
--  OUTPUT: swapped X=p(q .) Y=a(b c(d e))
--  OUTPUT: swap parts X=p(c(d e) .) Y=a(b q)
--  OUTPUT: swap children Y=a(q b)
--  OUTPUT: swap deep X=p(c(d e) .) Y=a(q b)
--  OUTPUT: moved Z=q Y=a(. b)
--  OUTPUT: moved again X=p(c(d e) .) Z=q
--  OUTPUT: detached d: Z=q spare=.
--  OUTPUT: detached q: Z=. spare=q total 20
--  OUTPUT: with: X=p(a(b .) .) total 111 Y total 101
--  OUTPUT: Y unaffected 101
--  OUTPUT: mirror X=p(. a(. b)) equal twice TRUE
--  OUTPUT: champion E 12 bracket E(B(B(A B) D(C D)) E(E(E F) G))
--  OUTPUT: players 1/7 GA 2 null TRUE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: X=a(b c(d e)) Y=p(q .)
--  OUTPUT: swapped X=p(q .) Y=a(b c(d e))
--  OUTPUT: swap parts X=p(c(d e) .) Y=a(b q)
--  OUTPUT: swap children Y=a(q b)
--  OUTPUT: swap deep X=p(c(d e) .) Y=a(q b)
--  OUTPUT: moved Z=q Y=a(. b)
--  OUTPUT: moved again X=p(c(d e) .) Z=q
--  OUTPUT: detached d: Z=q spare=.
--  OUTPUT: detached q: Z=. spare=q total 20
--  OUTPUT: with: X=p(a(b .) .) total 111 Y total 101
--  OUTPUT: Y unaffected 101
--  OUTPUT: mirror X=p(. a(. b)) equal twice TRUE
--  OUTPUT: champion E 12 bracket E(B(B(A B) D(C D)) E(E(E F) G))
--  OUTPUT: players 1/7 GA 2 null TRUE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: X=a(b c(d e)) Y=p(q .)
--  OUTPUT: swapped X=p(q .) Y=a(b c(d e))
--  OUTPUT: swap parts X=p(c(d e) .) Y=a(b q)
--  OUTPUT: swap children Y=a(q b)
--  OUTPUT: swap deep X=p(c(d e) .) Y=a(q b)
--  OUTPUT: moved Z=q Y=a(. b)
--  OUTPUT: moved again X=p(c(d e) .) Z=q
--  OUTPUT: detached d: Z=q spare=.
--  OUTPUT: detached q: Z=. spare=q total 20
--  OUTPUT: with: X=p(a(b .) .) total 111 Y total 101
--  OUTPUT: Y unaffected 101
--  OUTPUT: mirror X=p(. a(. b)) equal twice TRUE
--  OUTPUT: champion E 12 bracket E(B(B(A B) D(C D)) E(E(E F) G))
--  OUTPUT: players 1/7 GA 2 null TRUE
