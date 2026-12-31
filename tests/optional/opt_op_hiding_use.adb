--  Use type clauses give the user-defined operators whose operands are null
--  or T, which hide the predefined ones (RM 8.4(8)), also after the freezing
--  of the operators and the end of an inner use package clause; optional
--  operands on the left, on the right and on both sides

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: done
--  TEST: run -gnatX0 -O2 -gnata
--  VALGRIND
--  OUTPUT: done

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Op_Hiding_Use is
   package P is
      type K is range -100 .. 100;
      function "+" (L, R : null or K) return null or K is
        (if L = null then 60 elsif R = null then 61 else 50);
      function "-" (L : null or K) return null or K is (51);
      function "<" (L, R : null or K) return Boolean is (True);

      --  The mixed profiles of a type declared with a null inclusion

      type T is null or range -100 .. 100;
      function "+" (L : T; R : not null T) return T is
        (if L = null then 60 else 50);
      function "-" (L : not null T) return not null T is (51);
      function "<" (L, R : T) return Boolean is (True);
   end P;

   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;

   Q  : constant P.K := 5;
   X  : constant null or P.K := 5;
   O  : null or P.K;
   V  : constant not null P.T := 5;
   Y  : constant P.T := 5;
   OT : P.T;

   function Val (E : null or P.K) return Integer is (Integer (P.K (E)));

   generic
   package G is
      function Sum (A : null or P.K; B : P.K) return Integer;
   end G;

   package body G is
      use type P.K;
      function Sum (A : null or P.K; B : P.K) return Integer is
        (Val (A + B) + Val (B + A) + Val (A + 1));
   end G;

   package Inst is new G;
begin
   declare
      use type P.K;
   begin
      Check ("values", Val (Q + 1) = 50 and then Val (Q + Q) = 50);
      Check ("left", Val (X + 1) = 50 and then Val (X + Q) = 50);
      Check ("right", Val (1 + X) = 50 and then Val (Q + X) = 50);
      Check ("both", Val (X + X) = 50);
      Check ("null", Val (null + X) = 60 and then Val (Q + null) = 61);
      Check ("calls", Val ("+" (X, 1)) = 50 and then Val ("+" (Q, X)) = 50);
      Check ("unary", Val (-X) = 51 and then Val (-Q) = 51);
      Check ("less", X < 1 and then 9 < X and then Q < 1 and then X < X);
      O := Q + 1;
      Check ("optional target", O = 50);

      declare
         use P;
      begin
         Check ("use package", Val (Q + 1) = 50);
      end;

      Check ("after use package", Val (Q + 1) = 50 and then Val (X + 1) = 50
        and then Val (-X) = 51 and then X < 1);
   end;

   declare
      use all type P.K;
   begin
      Check ("use all type", Val (Q + 1) = 50 and then Val (X + 1) = 50
        and then Val (-Q) = 51 and then Q < 1);
   end;

   declare
      use type P.T;
   begin
      OT := Y + 1;
      Check ("T left", OT = 50);
      OT := V + V;
      Check ("T values", OT = 50);
      OT := V + Y;
      Check ("T right", OT = 50);
      OT := null + V;
      Check ("T null", OT = 60);
      OT := -Y;
      Check ("T unary", OT = 51);
      Check ("T less", Y < 1 and then 9 < V and then V < V);
   end;

   Check ("instance", Inst.Sum (5, 5) = 150);
   Put_Line ("done");
end Opt_Op_Hiding_Use;
