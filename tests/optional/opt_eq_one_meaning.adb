--  Equalities of optional objects that have only one meaning, whatever the
--  use clauses: the other functions return a type without equality, the
--  equality is a generic actual, or the operator is an expanded name

with Ada.Containers.Vectors;
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Eq_One_Meaning is

   procedure Check (Name : String; Ok : Boolean) is
   begin
      if not Ok then
         Put_Line ("wrong: " & Name);
      end if;
   end Check;

   package Q is
      type R is record
         A : Integer;
      end record;
      type Lim is limited record
         A : Integer;
      end record;
      type Lpriv is limited private;
      protected type Prot is
         procedure X;
      end Prot;

      function "=" (L : R; X : Integer) return Boolean is (False);

      function I (N : Integer := 1) return Integer is (N);
      function I (N : Integer := 1) return null or R is (R'(A => 1));
   private
      type Lpriv is limited record
         A : Integer;
      end record;
   end Q;

   package body Q is
      protected body Prot is
         procedure X is null;
      end Prot;
   end Q;

   subtype Oq is null or Q.R;

   function F return Q.Lim is (A => 1);
   function F return Oq is (Q.R'(A => 3));

   function G return Q.Lpriv is
   begin
      return R : Q.Lpriv;
   end G;
   function G return Oq is (Q.R'(A => 3));

   function H return Q.Prot is
   begin
      return R : Q.Prot;
   end H;
   function H return Oq is (Q.R'(A => 3));

   O : constant Oq := Q.R'(A => 1);

   generic
      type T is private;
      with function "=" (L, R : T) return Boolean is <>;
   function Eq (L, R : T) return Boolean;
   function Eq (L, R : T) return Boolean is (L = R);

   function E1 is new Eq (Oq);
   function E2 is new Eq (Oq, "=");
   function E3 is new Eq (Oq, "/=");

   package V is new Ada.Containers.Vectors (Positive, Oq);
   V1, V2 : V.Vector;
   use type V.Vector;

begin
   --  Limited types without equality

   Check ("F", F = F and then not (F /= F) and then "=" (F, F));
   Check ("G", G = G and then not (G /= G) and then "=" (G, G));
   Check ("H", H = H and then not (H /= H) and then "=" (H, H));
   Check ("F, G, H", F = G and then G = H);
   declare
      use Q;
   begin
      Check ("F use", F = F and then not (F /= F) and then "=" (F, F));
      Check ("G use", G = G and then not (G /= G) and then "=" (G, G));
   end;

   --  Generic actuals

   Check ("E1", E1 (O, O));
   Check ("E2", E2 (O, O));
   Check ("E3", not E3 (O, O));
   V1.Append (O);
   V2.Append (O);
   Check ("V", V1 = V2);
   declare
      use type Q.R;
      function E4 is new Eq (Oq);
      function E5 is new Eq (Oq, "=");
   begin
      Check ("E4", E4 (O, O));
      Check ("E5", E5 (O, O));
   end;

   --  An expanded name. The equality of Q for an Integer, for which O is
   --  converted, is only used if there is no other.

   Check ("I, I", Q."=" (Q.I, Q.I));
   Check ("O, I", Q."=" (O, Q.I));
   Check ("O, I /=", not Q."/=" (O, Q.I));
   Check ("O, 1", not Q."=" (O, 1));
   Check ("O, 1 /=", Q."/=" (O, 1));
   declare
      use Q;
   begin
      Check ("O, I use", "=" (O, I) and then O = I);
      Check ("O, 1 use", not "=" (O, 1));
   end;

   Put_Line ("done");
end Opt_Eq_One_Meaning;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -O2 -gnata
--  OUTPUT: done
