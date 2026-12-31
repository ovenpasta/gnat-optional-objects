--  A formal type derived from K has the operators and other subprograms of K
--  whose profile only has null or K, or has operands or a result with null or
--  K, not the predefined operators: also if the actual overrides them
--  (12.5.1(20..21))

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_formal_op_p.ads support/opt_formal_op_p.adb
--  WITH: support/opt_formal_op_g.ads support/opt_formal_op_g.adb
--  VALGRIND
--  OUTPUT: done

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_formal_op_p.ads support/opt_formal_op_p.adb
--  WITH: support/opt_formal_op_g.ads support/opt_formal_op_g.adb
--  VALGRIND
--  OUTPUT: done

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Formal_Op_P;
with Opt_Formal_Op_G;
procedure Opt_Formal_Op is
   package P renames Opt_Formal_Op_P;

   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;

   type D is new P.K;
   type D2 is new P.K;
   function "+" (L, R : D2) return D2 is (26);
   function "-" (L : null or D2) return null or D2 is (27);
   type DR is new P.R;

   generic
      type T is new P.K;
      type U is new P.R;
      Name : String;
      with package G is new Opt_Formal_Op_G (T, U);
   procedure Test;

   procedure Test is
      function Ins is new G.Inner;
   begin
      Check (Name & " +", Integer (G.Add (3, 2)) = 50);
      Check (Name & " -", Integer (G.Neg (3)) = 51);
      Check (Name & " *", Integer (G.Mul (3, 2)) = 52);
      Check (Name & " <", G.Less (3, 2));
      Check (Name & " W", Integer (G.Add_1 (3)) = 50);
      Check (Name & " F", Integer (G.Call_F (3)) = 53);
      Check (Name & " Q", G.Call_Q (3) = 54);
      Check (Name & " renaming", Integer (G.Ren (3, 2)) = 50);
      Check (Name & " box", Integer (Ins (3)) = 50);
      Check (Name & " record", G.Add ((X => 1), U'(X => 2)).X = 63);
   end Test;

   package G1 is new Opt_Formal_Op_G (P.K, P.R);
   package G2 is new Opt_Formal_Op_G (D, DR);
   package G3 is new Opt_Formal_Op_G (D2, DR);
   procedure Test_1 is new Test (P.K, P.R, "K", G1);
   procedure Test_2 is new Test (D, DR, "D", G2);
   procedure Test_3 is new Test (D2, DR, "D2", G3);
begin
   Test_1;
   Test_2;
   Test_3;
   Put_Line ("done");
end Opt_Formal_Op;
