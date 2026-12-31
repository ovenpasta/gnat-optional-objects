--  Membership tests in subtypes that include null and have predicates, also
--  before the subtype is frozen

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pred_Membership is
   subtype O is null or Integer;

   package P is
      subtype S is O with Predicate => S = null or else Integer'(S) > 3;
      function F (X : O) return Boolean is (X in S);
      subtype R is S range 1 .. 9;
      B : Boolean := O'(1) in S;
   end P;

   generic
   package G is
      subtype S is O with Dynamic_Predicate => S /= 1;
      function F (X : O) return Boolean is (X in S);
      function F2 (X : O) return Boolean;
   end G;

   package body G is
      subtype T is S range 1 .. 5;
      function F2 (X : O) return Boolean is
      begin
         return X in T;
      end F2;
   end G;

   package I is new G;
   use P;

   procedure Test (X : O) is
      subtype S3 is S;
      subtype S4 is O with Predicate => S4 in S and S4 /= 9;
      Tests : constant array (1 .. 8) of Boolean :=
        (F (X), X in R, X in S, I.F (X), I.F2 (X), X in S3, X in S4,
         X not in R);
   begin
      for T of Tests loop
         Put (if T then 'T' else 'F');
      end loop;
      New_Line;
   end Test;

begin
   Test (null);
   Test (1);
   Test (5);
   Test (9);
   Put_Line (B'Image);
end Opt_Pred_Membership;

--  TEST: run -gnatX0
--  OUTPUT: TTTTTTTF
--  OUTPUT: FFFFFFFT
--  OUTPUT: TTTTTTTF
--  OUTPUT: TTTTFTFF
--  OUTPUT: FALSE

--  TEST: run -gnatX0 -gnata
--  OUTPUT: TTTTTTTF
--  OUTPUT: FFFFFFFT
--  OUTPUT: TTTTTTTF
--  OUTPUT: TTTTFTFF
--  OUTPUT: FALSE

--  TEST: run -gnatX0 -gnatVa -O2
--  OUTPUT: TTTTTTTF
--  OUTPUT: FFFFFFFT
--  OUTPUT: TTTTTTTF
--  OUTPUT: TTTTFTFF
--  OUTPUT: FALSE
