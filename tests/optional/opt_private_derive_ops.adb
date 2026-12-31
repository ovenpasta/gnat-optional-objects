--  Types derived from a type that includes null where its full view is
--  visible: the operations declared for the partial view are inherited too,
--  wherever the derived type is declared

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Private_Derive_P.Child;

procedure Opt_Private_Derive_Ops is
   Bad : Natural := 0;
   Tot : Natural := 0;

   procedure Check (Id : Integer; OK : Boolean) is
   begin
      Tot := Tot + 1;

      if not OK then
         Bad := Bad + 1;
         Put_Line ("wrong:" & Id'Image);
      end if;
   end Check;

   package Pk is
      type P is private;

      function "+" (A, B : P) return P;
      function Make (I : Integer) return P;
      function Image (X : P) return String;
      procedure Clear (X : in out P);

      type Q is private;                           --  derived from P
      function Make_Q (I : Integer) return Q;

      type Acc;                                    --  an incomplete view
      function Deref (X : access Acc) return Integer;
      type Acc is null or range 0 .. 100;

      procedure Test;

   private
      type P is null or range 0 .. 100;

      function "*" (A, B : P) return P;            --  after the full view

      type Q is new P;
      type In_Private is new P range 0 .. 50;

      subtype Even is P with Dynamic_Predicate => Even mod 2 = 0;
      type In_Pred is new Even;
      type In_Acc is new Acc;

      package Nested is
         type In_Nested is new P;
      end Nested;
   end Pk;

   package body Pk is
      type In_Body is new P;
      type In_Second is new In_Body;

      function "+" (A, B : P) return P is
        (if A = null or else B = null then null else 50);
      function "*" (A, B : P) return P is (40);
      function Make (I : Integer) return P is (P (I));
      function Make_Q (I : Integer) return Q is (Q (I));
      function Image (X : P) return String is ("P" & X'Image);
      function Deref (X : access Acc) return Integer is (Integer (X.all));

      procedure Clear (X : in out P) is
      begin
         X := null;
      end Clear;

      generic
         type T is private;
         Two, Fifty, Forty : T;
         with function "+" (A, B : T) return T is <>;
         with function "*" (A, B : T) return T is <>;
         with function Make (I : Integer) return T is <>;
         with function Image (X : T) return String is <>;
         with procedure Clear (X : in out T) is <>;
      procedure Try (Id : Integer);

      procedure Try (Id : Integer) is
         X : T := Make (7);
         N : T;
      begin
         Check (Id, X + Two = Fifty and then X * Two = Forty);
         Check (Id + 1, X + N = N and then Image (X + N) = "PNULL");
         Check (Id + 2, Image (Two) = "P 2");
         Clear (X);
         Check (Id + 3, X = N);
      end Try;

      procedure Test is
         use Nested;

         type In_Subp is new P;

         procedure Try_Q       is new Try (Q, 2, 50, 40);
         procedure Try_Private is new Try (In_Private, 2, 50, 40);
         procedure Try_Nested  is new Try (In_Nested, 2, 50, 40);
         procedure Try_Body    is new Try (In_Body, 2, 50, 40);
         procedure Try_Second  is new Try (In_Second, 2, 50, 40);
         procedure Try_Subp    is new Try (In_Subp, 2, 50, 40);

         E : In_Body := 7;
         F : In_Pred := 8;
         G : aliased In_Acc := 9;

      begin
         Try_Q (10);
         Try_Private (20);
         Try_Nested (30);
         Try_Body (40);
         Try_Second (50);
         Try_Subp (60);

         E := E + 2;
         Check (1, E = 50 and then E - 2 = 48);
         F := F + 2;
         Check (2, F = 50 and then Image (F) = "P 50");
         F := F + null;
         Check (3, F = null);
         Check (4, Deref (G'Access) = 9);

         declare
            type In_Block is new P;
            B : In_Block := Make (3);
         begin
            B := B + 1;
            Check (5, Image (B) = "P 50");
         end;
      end Test;
   end Pk;

   package Outside is
      type D is new Pk.P;
   end Outside;

   use Outside;

begin
   Pk.Test;
   Check (6, Image (Make (7) + D'(Make (2))) = "P 50");
   Check (7, Opt_Private_Derive_P.Child.Test);
   Put_Line (Bad'Image & " of" & Tot'Image);
end Opt_Private_Derive_Ops;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  0 of 31
--  WITH: support/opt_private_derive_p.ads support/opt_private_derive_p.adb
--  WITH: support/opt_private_derive_p-child.ads
--  WITH: support/opt_private_derive_p-child.adb
--  TEST: run -gnatX0 -gnata -gnatVa -O2 -gnatn
--  OUTPUT:  0 of 31
--  WITH: support/opt_private_derive_p.ads support/opt_private_derive_p.adb
--  WITH: support/opt_private_derive_p-child.ads
--  WITH: support/opt_private_derive_p-child.adb
