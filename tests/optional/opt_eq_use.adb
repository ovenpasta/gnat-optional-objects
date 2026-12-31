--  A use clause does not change the meaning of an equality whose operands
--  have an interpretation as optional objects: O = F compares two optional
--  objects if a function F returns one, and does not convert O or the value
--  of another function F. If the functions of both operands return T or
--  null or T, the equality is the one of T, when it is visible.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Eq_Use_P;
procedure Opt_Eq_Use is
   package P renames Opt_Eq_Use_P;

   procedure Check (Name : String; N : Integer; Ok : Boolean) is
   begin
      if not Ok then
         Put_Line ("wrong: " & Name & N'Image);
      end if;
   end Check;

   generic
   package Gen is
      procedure Run;
   end Gen;

   procedure No_Use is
   begin
      Check ("No_Use", 1, P.OT = P.F);
      Check ("No_Use", 2, P.F = P.OT);
      Check ("No_Use", 3, not (P.OT /= P.F));
      Check ("No_Use", 4, not (P.F /= P.OT));
      Check ("No_Use", 5, "=" (P.OT, P.F));
      Check ("No_Use", 6, "=" (P.F, P.OT));
      Check ("No_Use", 7, P.OR1 = P.G);
      Check ("No_Use", 8, P.G = P.OR1);
      Check ("No_Use", 9, not (P.OR1 /= P.G));
      Check ("No_Use", 10, not (P.G /= P.OR1));
      Check ("No_Use", 11, "=" (P.OR1, P.G));
      Check ("No_Use", 12, "=" (P.G, P.OR1));
      Check ("No_Use", 13, P.OT = P.K);
      Check ("No_Use", 14, P.K = P.OT);
      Check ("No_Use", 15, not (P.OT /= P.K));
      Check ("No_Use", 16, not (P.K /= P.OT));
      Check ("No_Use", 17, "=" (P.OT, P.K));
      Check ("No_Use", 18, "=" (P.K, P.OT));
      Check ("No_Use", 19, P.OT = P.J);
      Check ("No_Use", 20, P.J = P.OT);
      Check ("No_Use", 21, not (P.OT /= P.J));
      Check ("No_Use", 22, not (P.J /= P.OT));
      Check ("No_Use", 23, "=" (P.OT, P.J));
      Check ("No_Use", 24, "=" (P.J, P.OT));
      Check ("No_Use", 25, P.K = P.F);
      Check ("No_Use", 26, P.J /= 6);
      Check ("No_Use", 27, P.J = P.J);
      Check ("No_Use", 28, not P."=" (P.N, P.N));
      Check ("No_Use", 29, not P."=" (P.M, P.M));
   end No_Use;

   procedure Use_P is
      use Opt_Eq_Use_P;
   begin
      Check ("Use_P", 1, P.OT = P.F);
      Check ("Use_P", 2, P.F = P.OT);
      Check ("Use_P", 3, not (P.OT /= P.F));
      Check ("Use_P", 4, not (P.F /= P.OT));
      Check ("Use_P", 5, "=" (P.OT, P.F));
      Check ("Use_P", 6, "=" (P.F, P.OT));
      Check ("Use_P", 7, P.OR1 = P.G);
      Check ("Use_P", 8, P.G = P.OR1);
      Check ("Use_P", 9, not (P.OR1 /= P.G));
      Check ("Use_P", 10, not (P.G /= P.OR1));
      Check ("Use_P", 11, "=" (P.OR1, P.G));
      Check ("Use_P", 12, "=" (P.G, P.OR1));
      Check ("Use_P", 13, P.OT = P.K);
      Check ("Use_P", 14, P.K = P.OT);
      Check ("Use_P", 15, not (P.OT /= P.K));
      Check ("Use_P", 16, not (P.K /= P.OT));
      Check ("Use_P", 17, "=" (P.OT, P.K));
      Check ("Use_P", 18, "=" (P.K, P.OT));
      Check ("Use_P", 19, P.OT = P.J);
      Check ("Use_P", 20, P.J = P.OT);
      Check ("Use_P", 21, not (P.OT /= P.J));
      Check ("Use_P", 22, not (P.J /= P.OT));
      Check ("Use_P", 23, "=" (P.OT, P.J));
      Check ("Use_P", 24, "=" (P.J, P.OT));
      Check ("Use_P", 25, P.K = P.F);
      Check ("Use_P", 26, P.J /= 6);
      Check ("Use_P", 27, P.J = P.J);
      Check ("Use_P", 28, not (P.N = P.N));
      Check ("Use_P", 29, P.N /= P.N);
      Check ("Use_P", 30, not "=" (P.N, P.N));
      Check ("Use_P", 31, "/=" (P.N, P.N));
      Check ("Use_P", 32, not (P.M = P.M));
      Check ("Use_P", 33, P.M /= P.M);
      Check ("Use_P", 34, not "=" (P.M, P.M));
      Check ("Use_P", 35, "/=" (P.M, P.M));
      Check ("Use_P", 36, not P."=" (P.N, P.N));
      Check ("Use_P", 37, not P."=" (P.M, P.M));
   end Use_P;

   procedure Use_Type is
      use type P.T; use type P.R;
   begin
      Check ("Use_Type", 1, P.OT = P.F);
      Check ("Use_Type", 2, P.F = P.OT);
      Check ("Use_Type", 3, not (P.OT /= P.F));
      Check ("Use_Type", 4, not (P.F /= P.OT));
      Check ("Use_Type", 5, "=" (P.OT, P.F));
      Check ("Use_Type", 6, "=" (P.F, P.OT));
      Check ("Use_Type", 7, P.OR1 = P.G);
      Check ("Use_Type", 8, P.G = P.OR1);
      Check ("Use_Type", 9, not (P.OR1 /= P.G));
      Check ("Use_Type", 10, not (P.G /= P.OR1));
      Check ("Use_Type", 11, "=" (P.OR1, P.G));
      Check ("Use_Type", 12, "=" (P.G, P.OR1));
      Check ("Use_Type", 13, P.OT = P.K);
      Check ("Use_Type", 14, P.K = P.OT);
      Check ("Use_Type", 15, not (P.OT /= P.K));
      Check ("Use_Type", 16, not (P.K /= P.OT));
      Check ("Use_Type", 17, "=" (P.OT, P.K));
      Check ("Use_Type", 18, "=" (P.K, P.OT));
      Check ("Use_Type", 19, P.OT = P.J);
      Check ("Use_Type", 20, P.J = P.OT);
      Check ("Use_Type", 21, not (P.OT /= P.J));
      Check ("Use_Type", 22, not (P.J /= P.OT));
      Check ("Use_Type", 23, "=" (P.OT, P.J));
      Check ("Use_Type", 24, "=" (P.J, P.OT));
      Check ("Use_Type", 25, P.K = P.F);
      Check ("Use_Type", 26, P.J /= 6);
      Check ("Use_Type", 27, P.J = P.J);
      Check ("Use_Type", 28, not (P.N = P.N));
      Check ("Use_Type", 29, P.N /= P.N);
      Check ("Use_Type", 30, not "=" (P.N, P.N));
      Check ("Use_Type", 31, "/=" (P.N, P.N));
      Check ("Use_Type", 32, not (P.M = P.M));
      Check ("Use_Type", 33, P.M /= P.M);
      Check ("Use_Type", 34, not "=" (P.M, P.M));
      Check ("Use_Type", 35, "/=" (P.M, P.M));
      Check ("Use_Type", 36, not P."=" (P.N, P.N));
      Check ("Use_Type", 37, not P."=" (P.M, P.M));
   end Use_Type;

   package body Gen is
      procedure No_Use is
      begin
         Check ("No_Use", 1, P.OT = P.F);
         Check ("No_Use", 2, P.F = P.OT);
         Check ("No_Use", 3, not (P.OT /= P.F));
         Check ("No_Use", 4, not (P.F /= P.OT));
         Check ("No_Use", 5, "=" (P.OT, P.F));
         Check ("No_Use", 6, "=" (P.F, P.OT));
         Check ("No_Use", 7, P.OR1 = P.G);
         Check ("No_Use", 8, P.G = P.OR1);
         Check ("No_Use", 9, not (P.OR1 /= P.G));
         Check ("No_Use", 10, not (P.G /= P.OR1));
         Check ("No_Use", 11, "=" (P.OR1, P.G));
         Check ("No_Use", 12, "=" (P.G, P.OR1));
         Check ("No_Use", 13, P.OT = P.K);
         Check ("No_Use", 14, P.K = P.OT);
         Check ("No_Use", 15, not (P.OT /= P.K));
         Check ("No_Use", 16, not (P.K /= P.OT));
         Check ("No_Use", 17, "=" (P.OT, P.K));
         Check ("No_Use", 18, "=" (P.K, P.OT));
         Check ("No_Use", 19, P.OT = P.J);
         Check ("No_Use", 20, P.J = P.OT);
         Check ("No_Use", 21, not (P.OT /= P.J));
         Check ("No_Use", 22, not (P.J /= P.OT));
         Check ("No_Use", 23, "=" (P.OT, P.J));
         Check ("No_Use", 24, "=" (P.J, P.OT));
         Check ("No_Use", 25, P.K = P.F);
         Check ("No_Use", 26, P.J /= 6);
         Check ("No_Use", 27, P.J = P.J);
         Check ("No_Use", 28, not P."=" (P.N, P.N));
         Check ("No_Use", 29, not P."=" (P.M, P.M));
      end No_Use;

      procedure Use_P is
         use Opt_Eq_Use_P;
      begin
         Check ("Use_P", 1, P.OT = P.F);
         Check ("Use_P", 2, P.F = P.OT);
         Check ("Use_P", 3, not (P.OT /= P.F));
         Check ("Use_P", 4, not (P.F /= P.OT));
         Check ("Use_P", 5, "=" (P.OT, P.F));
         Check ("Use_P", 6, "=" (P.F, P.OT));
         Check ("Use_P", 7, P.OR1 = P.G);
         Check ("Use_P", 8, P.G = P.OR1);
         Check ("Use_P", 9, not (P.OR1 /= P.G));
         Check ("Use_P", 10, not (P.G /= P.OR1));
         Check ("Use_P", 11, "=" (P.OR1, P.G));
         Check ("Use_P", 12, "=" (P.G, P.OR1));
         Check ("Use_P", 13, P.OT = P.K);
         Check ("Use_P", 14, P.K = P.OT);
         Check ("Use_P", 15, not (P.OT /= P.K));
         Check ("Use_P", 16, not (P.K /= P.OT));
         Check ("Use_P", 17, "=" (P.OT, P.K));
         Check ("Use_P", 18, "=" (P.K, P.OT));
         Check ("Use_P", 19, P.OT = P.J);
         Check ("Use_P", 20, P.J = P.OT);
         Check ("Use_P", 21, not (P.OT /= P.J));
         Check ("Use_P", 22, not (P.J /= P.OT));
         Check ("Use_P", 23, "=" (P.OT, P.J));
         Check ("Use_P", 24, "=" (P.J, P.OT));
         Check ("Use_P", 25, P.K = P.F);
         Check ("Use_P", 26, P.J /= 6);
         Check ("Use_P", 27, P.J = P.J);
         Check ("Use_P", 28, not (P.N = P.N));
         Check ("Use_P", 29, P.N /= P.N);
         Check ("Use_P", 30, not "=" (P.N, P.N));
         Check ("Use_P", 31, "/=" (P.N, P.N));
         Check ("Use_P", 32, not (P.M = P.M));
         Check ("Use_P", 33, P.M /= P.M);
         Check ("Use_P", 34, not "=" (P.M, P.M));
         Check ("Use_P", 35, "/=" (P.M, P.M));
         Check ("Use_P", 36, not P."=" (P.N, P.N));
         Check ("Use_P", 37, not P."=" (P.M, P.M));
      end Use_P;

      procedure Run is
      begin
         No_Use;
         Use_P;
      end Run;
   end Gen;

   package Inst is new Gen;

   --  The same with local types

   type T is range 1 .. 100;
   type R is record
      A : Integer := 5;
   end record;
   function F return T;
   function F return null or T;
   function G return R;
   function G return null or R;
   O1 : null or T;
   O2 : null or R;
   function F return T is (5);
   function F return null or T is (null);
   function G return R is ((A => 5));
   function G return null or R is (null);
begin
   No_Use;
   Use_P;
   Use_Type;
   Inst.Run;
   Check ("local", 1, O1 = F and then F = O1 and then not (O1 /= F));
   Check ("local", 2, O2 = G and then G = O2 and then not (G /= O2));
   Check ("local", 3, "=" (O1, F) and then "=" (G, O2));
   Put_Line ("done");
end Opt_Eq_Use;

--  TEST: run -gnatX0
--  WITH: support/opt_eq_use_p.ads support/opt_eq_use_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  WITH: support/opt_eq_use_p.ads support/opt_eq_use_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_eq_use_p.ads support/opt_eq_use_p.adb
--  OUTPUT: done
