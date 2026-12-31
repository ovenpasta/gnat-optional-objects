--  Calls in functional notation of user-defined operators that return null
--  or T, with actuals that are overloaded calls returning null or T: the
--  result is an optional object, not a value of T, whatever the formals are

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: done
--  TEST: run -gnatX0 -O2 -gnata
--  VALGRIND
--  OUTPUT: done

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Op_Hiding_Calls is
   package P is
      type R is record
         X : Integer;
      end record;
      function "+" (L : R; Q : P.R) return null or P.R is (X => 60);
      function "-" (L : R) return null or P.R is (X => 61);
      function "*" (L : R; Q : null or P.R) return null or P.R is (null);

      type K is range -100 .. 100;
      function "+" (L, R : K) return null or K is (50);
      function "-" (L : K) return null or K is (51);

      type S is new String;
      function "&" (L, R : S) return null or S is ("user");
   end P;
   use P;

   --  The overloaded actuals

   function U return null or R is (X => 1);
   function U return Boolean is (True);
   function G return null or K is (4);
   function G return Boolean is (False);
   function T return null or S is ("x");
   function T return null or K is (3);

   function Val (X : R) return Integer is (X.X);
   function Val (X : K) return Integer is (Integer (X));
   function Str (X : S) return String is (String (X));

   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;

   R1 : constant R := (X => 0);
   K1 : constant K := 1;
   S1 : constant S := "a";
   OR1 : null or R;
   OK1 : null or K;
   OS1 : null or S;
   VR  : R;
   VK  : K;
begin
   Check ("record left", Val ("+" (U, R1)) = 60);
   Check ("record right", Val ("+" (R1, U)) = 60);
   Check ("record both", Val ("+" (U, U)) = 60);
   Check ("record named", Val ("+" (Q => U, L => R1)) = 60);
   Check ("record expanded", Val (P."+" (U, R1)) = 60);
   Check ("record unary", Val ("-" (U)) = 61 and then Val (P."-" (U)) = 61);
   Check ("record infix", Val (U + R1) = 60 and then Val (-U) = 61);

   Check ("scalar left", Val ("+" (G, K1)) = 50);
   Check ("scalar right", Val ("+" (1, G)) = 50);
   Check ("scalar named", Val ("+" (R => K1, L => G)) = 50);
   Check ("scalar expanded", Val (P."+" (K1, G)) = 50);
   Check ("scalar unary", Val ("-" (G)) = 51 and then Val (P."-" (G)) = 51);
   Check ("nested", Val ("-" ("+" (G, K1))) = 51);

   Check ("string left", Str ("&" (T, S1)) = "user");
   Check ("string right", Str ("&" (S1, T)) = "user");
   Check ("string both", Str ("&" (T, T)) = "user");
   Check ("string expanded", Str (P."&" (S1, T)) = "user");

   --  Assignment to objects, optional or not

   OR1 := "+" (U, R1);
   VR  := "-" (U);
   Check ("record target", OR1.X = 60 and then VR.X = 61);
   OK1 := "+" (G, K1);
   VK  := "-" (G);
   Check ("scalar target", OK1 = 50 and then VK = 51);
   OS1 := "&" (T, S1);
   Check ("string target", OS1 = "user");

   --  A null result

   OR1 := "*" (U, R1);
   Check ("null result", OR1 = null and then "*" (U, U) = null);

   begin
      VR := "*" (U, R1);
      Check ("no exception", False);
   exception
      when Constraint_Error => null;
   end;

   Put_Line ("done");
end Opt_Op_Hiding_Calls;
