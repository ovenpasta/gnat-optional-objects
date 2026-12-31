--  A user-defined operator for null or T is a homograph of the predefined
--  operator of T, since T and null or T are subtypes of one type: it hides
--  the predefined one where the same operator for T would (RM 8.3, 8.4)

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_op_hiding_p.ads support/opt_op_hiding_p.adb support/opt_op_hiding_p-in_subunit.adb support/opt_op_hiding_p-c.ads support/opt_op_hiding_p-c.adb support/opt_op_hiding_q.ads support/opt_op_hiding_g.ads support/opt_op_hiding_g.adb
--  VALGRIND
--  OUTPUT: done
--  TEST: run -gnatX0 -O2 -gnata
--  WITH: support/opt_op_hiding_p.ads support/opt_op_hiding_p.adb support/opt_op_hiding_p-in_subunit.adb support/opt_op_hiding_p-c.ads support/opt_op_hiding_p-c.adb support/opt_op_hiding_q.ads support/opt_op_hiding_g.ads support/opt_op_hiding_g.adb
--  VALGRIND
--  OUTPUT: done

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Op_Hiding_P;
with Opt_Op_Hiding_P.C;
with Opt_Op_Hiding_Q;
with Opt_Op_Hiding_G;
procedure Opt_Op_Hiding is
   package P renames Opt_Op_Hiding_P;

   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;

   Q  : constant P.K := 5;
   QP : constant P.P := 5;

   package Inst is new Opt_Op_Hiding_G (P.K);
begin
   --  Directly visible: before the declaration, after it, inner scopes, and
   --  profiles with null at some places only

   B1 : declare
      type K is range -100 .. 100;
      A : constant K := 5;
      Before : constant K := A + 1;
      function "+" (L, R : null or K) return null or K is (50);
      function "-" (L : null or K; R : K) return K is (51);
      function "*" (L, R : K) return null or K is (52);
      function "/" (L : K; R : null or K) return null or K is (null);
      function "-" (L : null or K) return null or K is (53);
      function ">" (L, R : null or K) return Boolean is (True);
      function "<=" (L, R : K) return null or Boolean is (True);
      After : constant K := A + 1;
      O     : null or K := A + 1;
      B     : Boolean;
   begin
      Check ("before", Before = 6);
      Check ("after", After = 50 and then O = 50);
      Check ("mixed", K'(A - 1) = 51 and then K'(A * 1) = 52);
      Check ("unary", K'(-A) = 53);
      Check ("literals", K'(2 + 7) = 50);
      Check ("nested", K'((A - 1) + (A * 2)) = 50);
      Check ("calls", K'("+" (A, 1)) = 50
        and then K'("+" (R => 1, L => A)) = 50
        and then K'("-" (A)) = 53
        and then K'(B1."+" (A, 1)) = 50);
      Check ("null", A / 1 = null and then "/" (A, 1) = null
        and then A + 1 /= null and then null = A / 1);
      Check ("relational", 1 > A);
      B := A <= 1;
      Check ("optional Boolean", B);
      O := A / 1;
      Check ("null target", O = null);
      O := 2 + 2;
      Check ("optional target", O = 50);

      begin
         O := K'(A / 1);
         Check ("no exception", False);
      exception
         when Constraint_Error => null;
      end;

      declare
         function "+" (L, R : null or K) return null or K is (70);
      begin
         Check ("inner scope", K'(A + 1) = 70);
         Check ("outer one", K'(Opt_Op_Hiding.B1."+" (A, 1)) = 50);
      end;
   end B1;

   --  Operator of the private part: visible in the body, a child body and a
   --  subunit, but not before its declaration, nor in the visible part of a
   --  child, nor outside

   declare
      use P;
      R : P.P;
   begin
      Check ("before the private part", Spec_Default = 10);
      Check ("body", In_Body (5) = 53);
      Check ("child", C.In_Child_Spec = 10 and then C.In_Child_Body (5) = 53);
      In_Subunit (5, R);
      Check ("subunit", R = 53);
      Check ("outside", QP * 2 = 10);
   end;

   --  Use clauses: the operators of the scope of the type hide the predefined
   --  ones. One of another package does if the predefined one is not visible.

   declare
      use P;
   begin
      Check ("use", K'(Q + 1) = 50 and then Q - 1 = 51
        and then K'(abs Q) = 52 and then Q < 1);
   end;

   declare
      use type P.K;
   begin
      Check ("use type", P.K'(Q + 1) = 50 and then Q - 1 = 51
        and then P.K'(abs Q) = 52 and then Q < 1);
   end;

   declare
      use Opt_Op_Hiding_Q;
      N  : constant P.M := 5;
      S  : constant P.NS := "ab";
      F  : constant P.Fl := 1.0;
      RK : constant P.K := Q * 1;
      RM : constant P.M := N and 1;
      RN : constant P.M := not N;
      RF : constant P.Fl := F / 2.0;
      RE : constant P.K := P."+" (Q, 1);
      S2 : null or P.NS;
   begin
      Check ("other package", P.K'Pos (RK) = 60);
      Check ("mod", P.M'Pos (RM) = 61 and then P.M'Pos (RN) = 62);
      Check ("string", String (P.NS'(S & "c")) = "user");
      S2 := S & "c";
      Check ("optional string", String (P.NS (S2)) = "user");
      Check ("float", Float (RF) = 63.0);
      Check ("expanded name", P.K'Pos (RE) = 50);
   end;

   --  Two user-defined operators: the one directly visible

   declare
      use P;
      function "+" (L : K; R : null or K) return null or K is (71);
   begin
      Check ("hides use-visible", K'(Q + 1) = 71);
   end;

   --  A type that inherits the operator, and one that overrides it

   declare
      package D is
         type D1 is new P.K;
         type D2 is new P.K;
         function "+" (L, R : null or D2) return null or D2 is (72);
         type D3 is new P.K;
         function "+" (L, R : D3) return D3 is (73);
      end D;
      use D;
      V1 : constant D1 := 5;
      V2 : constant D2 := 5;
      V3 : constant D3 := 5;
   begin
      Check ("inherited", D1'(V1 + 1) = 50);
      Check ("overridden", D2'(V2 + 1) = 72);
      Check ("overridden without null", D3'(V3 + 1) = 73);
   end;

   --  Generic templates and instances

   declare
      use type P.K, Inst.L;
      function Global_Opt return P.K is (Inst.Global_Opt (5));
   begin
      Check ("template", Inst.Global (5) = 50 and then Global_Opt = 50);
      Check ("type of the template", Inst.Local (5) = 54);
      Check ("formal type", Inst.Formal (5) = 6);
      Check ("instance", Inst.L'(Inst.Local (5) + 1) = 54);
   end;

   Put_Line ("done");
end Opt_Op_Hiding;
