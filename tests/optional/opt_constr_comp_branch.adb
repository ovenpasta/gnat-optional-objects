--  The values of the branches of conditional expressions, converted to a
--  constrained subtype in an aggregate, a declaration or a return statement,
--  are finalized. "Live" counts the controlled values.

with Ada.Finalization;
with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Constr_Comp_Branch is
   Live : Integer := 0;

   package Counted is
      type Rec (D : Integer) is new Ada.Finalization.Controlled with record
         V : Integer;
      end record;
      procedure Initialize (X : in out Rec);
      procedure Adjust (X : in out Rec);
      procedure Finalize (X : in out Rec);
   end Counted;

   package body Counted is
      procedure Initialize (X : in out Rec) is
      begin
         Live := Live + 1;
      end Initialize;

      procedure Adjust (X : in out Rec) is
      begin
         Live := Live + 1;
      end Adjust;

      procedure Finalize (X : in out Rec) is
      begin
         Live := Live - 1;
      end Finalize;
   end Counted;

   use Counted;

   subtype OA is null or Rec;
   subtype O5 is null or Rec (5);
   subtype Q5 is null or Rec (5);
   type Arr is array (1 .. 2) of O5;
   type Holder is record
      N : Integer;
      C : O5;
   end record;

   I : constant Integer := Integer'Value ("1");

   procedure Test is
      V : Rec (5);
      Y : constant OA := V;
      Q : constant Q5 := V;
      A : Arr;
      H : Holder;

      function F (X : Integer) return Q5 is (if X = 1 then Q else null);
      function G (X : Integer) return OA is (if X = 1 then Y else null);

      function Extended return O5 is
      begin
         return Z : O5 := (if I = 1 then Q5'(V) else null) do
            null;
         end return;
      end Extended;
   begin
      for K in 1 .. 10 loop
         A := (1 => null, 2 => (if I = 1 then V else null));
         A := (1 => null, 2 => (if I = 1 then Y else null));
         A := (1 => null, 2 => (if I = 1 then G (1) else Y));
         A := (1 => null, 2 => (case I is when 1 => F (1),
                                          when others => null));
         H := (N => 1, C => (case I is when 1 => F (1),
                                       when others => null));
         H := (N => 1, C => (case I is when 1 => G (1),
                                       when others => Y));
         H := (N => 1,
               C => (if I = 1
                     then (declare Z : constant Integer := 1; begin Y)
                     else null));
         H.C := Extended;

         declare
            D : constant O5 :=
              (if I = 1
               then (declare Z : constant Integer := 1; begin Q5'(V))
               else null);
         begin
            H.C := D;
         end;
      end loop;

      --  V, Y, Q, A (2) and H.C

      Put_Line ("Live" & Live'Image & H.C.D'Image & A (2).D'Image);
   end Test;
begin
   Test;
   Put_Line ("Live" & Live'Image);
end Opt_Constr_Comp_Branch;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: Live 5 5 5
--  OUTPUT: Live 0

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  VALGRIND
--  OUTPUT: Live 5 5 5
--  OUTPUT: Live 0

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: Live 5 5 5
--  OUTPUT: Live 0
