--  A deferred constant and its completion, declared with "not null S" or with
--  a constraint of S, S being a subtype that includes null (RM 7.4(6): the
--  subtypes must match statically if the first one is constrained)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Constr_Deferred is
   subtype Small is Integer range 1 .. 100;
   type Real is digits 6;
   subtype Opt_Small is null or Small;
   subtype Opt_Real is null or Real;
   subtype Pred is Opt_Small with Dynamic_Predicate => Pred /= 7;
   subtype Pred_5 is Pred range 1 .. 5;

   package P is
      A1 : constant not null Opt_Small range 10 .. 20;
      A2 : constant not null Opt_Real range 1.0 .. 2.0;
      A3 : constant Opt_Small range 10 .. 20;
      A5 : constant Pred_5;

      B1 : constant not null Opt_Small;
      B2 : constant not null Opt_Small;
      B3 : constant Small;
      B4 : constant Integer range 1 .. 100;
      B5 : constant not null Opt_Small range 10 .. 20;
      B6 : constant Small range 10 .. 20;
      B7 : constant Opt_Small range 10 .. 20;
      B8 : constant null or Integer range 10 .. 20;

      --  Real is not constrained

      C1 : constant null or Real;
      C2 : constant Opt_Real;
      C3 : constant not null Opt_Real;
      C4 : constant Real;
   private
      A1 : constant not null Opt_Small range 10 .. 20 := 11;
      A2 : constant not null Opt_Real range 1.0 .. 2.0 := 1.5;
      A3 : constant Opt_Small range 10 .. 20 := 13;
      A5 : constant Pred_5 := 5;

      B1 : constant not null Opt_Small := 21;
      B2 : constant Small := 22;
      B3 : constant not null Opt_Small := 23;
      B4 : constant not null Opt_Small := 24;
      B5 : constant Integer range 10 .. 20 := 15;
      B6 : constant not null Opt_Small range 10 .. 20 := 16;
      B7 : constant null or Small range 10 .. 20 := 17;
      B8 : constant Opt_Small range 10 .. 20 := 18;

      C1 : constant null or Real range 1.0 .. 2.0 := null;
      C2 : constant Opt_Real range 1.0 .. 2.0 := 1.5;
      C3 : constant not null Opt_Real range 1.0 .. 2.0 := 1.5;
      C4 : constant not null Opt_Real range 1.0 .. 2.0 := 1.5;
   end P;
   use P;
begin
   Put_Line (A1'Image & B1'Image & B2'Image & B3'Image & B4'Image
             & B5'Image & B6'Image);
   if A2 /= 1.5 or else A3 /= 13 or else A5 /= 5 or else B7 /= 17
     or else B8 /= 18 or else C1 /= null or else C2 /= 1.5 or else C3 /= 1.5
     or else C4 /= 1.5
   then
      Put_Line ("FAIL");
   end if;
end Opt_Constr_Deferred;

--  TEST: run -gnatX0 -gnata -gnatws
--  OUTPUT:  11 21 22 23 24 15 16
