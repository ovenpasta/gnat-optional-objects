--  The assertion policy of the predicate of S, a subtype that includes null,
--  is the same for S and "S range A .. B": that of the declaration of S for
--  Dynamic_Predicate, that of the check for Predicate (as for the subtypes
--  that do not include null)

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;
procedure Opt_Pred_Policy is
   function Id (X : Integer) return Integer is (X);

   package Checked is
      pragma Assertion_Policy (Check);
      subtype O is null or Integer;
      subtype S is O with Dynamic_Predicate => S /= 7;
      subtype S_In is S range 1 .. 9;
      type Rec is record
         C : S range 1 .. 9;
      end record;
      type Arr is array (1 .. 2) of S range 1 .. 9;
   end Checked;

   package Ignored is
      pragma Assertion_Policy (Ignore);
      subtype O is null or Integer;
      subtype S is O with Dynamic_Predicate => S /= 7;
   end Ignored;

   subtype O is null or Integer;
   subtype D is O with Predicate => D /= 7;
   subtype D_Range is D range 1 .. 9;

   generic
      Name : String;
      with procedure Run;
   procedure Try;

   procedure Try is
   begin
      Run;
      Put (' ' & Name);
   exception
      when Assertion_Error => null;
   end Try;

   subtype C_Range is Checked.S range 1 .. 9;

   procedure P1 is X : Checked.S := Id (7); begin null; end P1;
   procedure P2 is X : Checked.S range 1 .. 9 := Id (7); begin null; end P2;
   procedure P3 is X : C_Range; begin X := Id (7); end P3;
   procedure P7 is X : Checked.S_In; begin X := Id (7); end P7;
   procedure P8 is X : Checked.Rec; begin X.C := Id (7); end P8;
   procedure P9 is X : Checked.Arr; begin X (1) := Id (7); end P9;

   procedure Q1 is X : Ignored.S := Id (7); begin null; end Q1;
   procedure Q2 is X : Ignored.S range 1 .. 9 := Id (7); begin null; end Q2;

   procedure R1 is X : D := Id (7); begin null; end R1;
   procedure R2 is X : D range 1 .. 9 := Id (7); begin null; end R2;
   procedure R3 is X : D_Range; begin X := Id (7); end R3;
   procedure R6 is X : D := 1; begin X := null; end R6;

   procedure T1 is new Try ("FAIL1", P1);
   procedure T2 is new Try ("FAIL2", P2);
   procedure T3 is new Try ("FAIL3", P3);
   procedure T7 is new Try ("FAIL7", P7);
   procedure T8 is new Try ("FAIL8", P8);
   procedure T9 is new Try ("FAIL9", P9);
   procedure U1 is new Try ("ignored", Q1);
   procedure U2 is new Try ("range", Q2);
   procedure V1 is new Try ("default", R1);
   procedure V2 is new Try ("range", R2);
   procedure V3 is new Try ("subtype", R3);
   procedure V6 is new Try ("null", R6);
begin
   T1; T2; T3; T7; T8; T9;
   U1; U2;
   V1; V2; V3; V6;
   New_Line;
end Opt_Pred_Policy;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT:  ignored range default range subtype null
--  TEST: run -gnatX0 -gnatws -gnata
--  OUTPUT:  ignored range null
--  TEST: run -gnatX0 -gnatws -gnata -O2
--  OUTPUT:  ignored range null
