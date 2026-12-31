--  A qualified expression O'(...) whose expected subtype is constrained: the
--  bounds and the predicate of O are checked, once, then the value is
--  converted to the expected subtype, also where the front end builds it in
--  place without the qualification (declarations, aggregates, extended
--  returns). The dependent expressions of a conditional expression slide.

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Constr_Comp_Qualpred is
   Count : Integer := 0;

   function Counted (B : Boolean) return Boolean is
   begin
      Count := Count + 1;
      return B;
   end Counted;

   subtype OS is null or String;
   subtype O2 is null or String (1 .. 2);
   subtype O3 is null or String (1 .. 3);
   subtype O5 is null or String (5 .. 7);

   subtype OP is null or String
     with Dynamic_Predicate => Counted (OP /= "bad");
   subtype P2 is null or String (1 .. 2)
     with Dynamic_Predicate => Counted (P2 /= "xx");
   subtype P3 is null or String (1 .. 3)
     with Dynamic_Predicate => Counted (P3 /= "bad");

   type Rec (D : Integer) is record
      V : Integer;
   end record;

   subtype R5 is null or Rec (5);
   subtype PR is null or Rec with Dynamic_Predicate => PR.V > 0;

   type Pair is record
      N : Integer;
      C : O3;
   end record;
   type Vec is array (1 .. 2) of O3;

   Yes : Boolean := True;
   V5  : constant String (5 .. 7) := "abc";
   Two : constant String := "ab";
   Bad : constant String := "bad";
   W   : OS := "cde";

   function F return OS is (W);

   procedure Put_Value (X : OS) is
   begin
      if X = null then
         Put (" null");
      else
         Put (X'First'Image & " " & String'(X));
      end if;
   end Put_Value;

   procedure Default (X : O3 := O5'(F)) is
   begin
      Put_Value (X);
   end Default;

   function Ext (N : Integer) return O3 is
   begin
      case N is
         when 1 =>
            return R : O3 := (case Yes is when True  => V5,
                                          when False => "zzz")
            do
               null;
            end return;

         when 2 =>
            return R : O3 := P3'((if Yes then F else null)) do
               null;
            end return;

         when others =>
            return R : O3 := P3'((if Yes then Bad else null)) do
               null;
            end return;
      end case;
   end Ext;

   --  Likewise without constraint

   function Plain (B : Boolean) return OS is
   begin
      return R : OS := OS'(if B then Two else Bad);
   end Plain;

   --  A new value qualified and converted in a branch

   function Branch (B : Boolean) return O3 is
   begin
      return R : O3 := (if B then O5'(V5) else null);
   end Branch;

   procedure Test (N : Integer) is
   begin
      Count := 0;
      Put (N'Image & ":");

      case N is
         when 1 =>
            declare X : O3 := OP'(Two); begin Put_Value (X); end;
         when 2 =>
            declare X : O3 := P2'(Two); begin Put_Value (X); end;
         when 3 =>
            declare X : O3 := OP'(V5); begin Put_Value (X); end;
         when 4 =>
            declare X : O3 := OP'(Bad); begin Put_Value (X); end;
         when 5 =>
            declare
               X : O3 := O2'((if Yes then "ab" else "cd"));
            begin
               Put_Value (X);
            end;
         when 6 =>
            declare
               X : O3 := OS'((if Yes then V5 else "cd"));
            begin
               Put_Value (X);
            end;
         when 7 =>
            declare X : O3 := P2'(OS'(Two)); begin Put_Value (X); end;
         when 8 =>
            declare X : O3 := P2'(OS'("xx")); begin Put_Value (X); end;
         when 9 =>
            declare X : R5 := PR'(Rec'(4, 1)); begin Put (X.V'Image); end;
         when 10 =>
            declare X : R5 := PR'(Rec'(5, 1)); begin Put (X.V'Image); end;
         when 11 =>
            declare X : R5 := PR'(Rec'(5, -1)); begin Put (X.V'Image); end;
         when 12 =>
            declare X : Vec := (OP'(Two), null); begin Put_Value (X (1)); end;
         when 13 =>
            declare X : Pair := (1, P2'(Two)); begin Put_Value (X.C); end;
         when 14 =>
            declare X : Vec := (OP'(V5), null); begin Put_Value (X (1)); end;

         --  The conditional expression is built in place in the aggregate

         when 15 =>
            declare
               X : Vec;
            begin
               X := (O3'((if Yes then F else null)), W);
               Put_Value (X (1));
               Put_Value (X (2));
            end;
         when 16 =>
            declare
               X : Pair := (1, OP'((case Yes is when True  => F,
                                                when False => null)));
            begin
               Put_Value (X.C);
            end;
         when 17 =>
            declare
               X : Pair;
            begin
               X := (2, O2'((if Yes then F else null)));
               Put_Value (X.C);
            end;
         when 18 =>
            declare
               X : O3 := P3'((if Yes then (if Yes then F else null)
                                     else null));
            begin
               Put_Value (X);
            end;
         when 19 => Default ((if Yes then V5 else null));
         when 20 => Default;
         when 21 => Put_Value (Ext (1));
         when 22 => Put_Value (Ext (2));
         when others => Put_Value (Ext (3));
      end case;

      --  In a conditional expression, a predicate is evaluated once more for
      --  the dependent expression, as for other types.

      if N < 18 then
         Put_Line (" predicate" & Count'Image);
      else
         Put_Line (if Count > 0 then " predicate" else "");
      end if;
   exception
      when Constraint_Error => Put_Line (" CE");
      when Assertion_Error  => Put_Line (" AE");
   end Test;

begin
   for N in 1 .. 23 loop
      Test (N);
   end loop;

   Put_Value (Plain (True));
   Put_Value (Plain (False));
   Put_Value (Branch (True));
   Put_Value (Branch (False));

   declare
      X : Vec;
   begin
      X := (1 => null, 2 => (if Yes then O5'(V5) else null));
      Put_Value (X (2));
   end;

   New_Line;
end Opt_Constr_Comp_Qualpred;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT:  1: CE
--  OUTPUT:  2: CE
--  OUTPUT:  3: 1 abc predicate 1
--  OUTPUT:  4: AE
--  OUTPUT:  5: CE
--  OUTPUT:  6: 1 abc predicate 0
--  OUTPUT:  7: CE
--  OUTPUT:  8: AE
--  OUTPUT:  9: CE
--  OUTPUT:  10: 1 predicate 0
--  OUTPUT:  11: AE
--  OUTPUT:  12: CE
--  OUTPUT:  13: CE
--  OUTPUT:  14: 1 abc predicate 1
--  OUTPUT:  15: 1 cde 1 cde predicate 0
--  OUTPUT:  16: 1 cde predicate 1
--  OUTPUT:  17: CE
--  OUTPUT:  18: 1 cde predicate
--  OUTPUT:  19: 1 abc
--  OUTPUT:  20: CE
--  OUTPUT:  21: 1 abc
--  OUTPUT:  22: 1 cde predicate
--  OUTPUT:  23: AE
--  OUTPUT:  1 ab 1 bad 1 abc null 1 abc

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  VALGRIND
--  OUTPUT:  1: CE
--  OUTPUT:  2: CE
--  OUTPUT:  3: 1 abc predicate 1
--  OUTPUT:  4: AE
--  OUTPUT:  5: CE
--  OUTPUT:  6: 1 abc predicate 0
--  OUTPUT:  7: CE
--  OUTPUT:  8: AE
--  OUTPUT:  9: CE
--  OUTPUT:  10: 1 predicate 0
--  OUTPUT:  11: AE
--  OUTPUT:  12: CE
--  OUTPUT:  13: CE
--  OUTPUT:  14: 1 abc predicate 1
--  OUTPUT:  15: 1 cde 1 cde predicate 0
--  OUTPUT:  16: 1 cde predicate 1
--  OUTPUT:  17: CE
--  OUTPUT:  18: 1 cde predicate
--  OUTPUT:  19: 1 abc
--  OUTPUT:  20: CE
--  OUTPUT:  21: 1 abc
--  OUTPUT:  22: 1 cde predicate
--  OUTPUT:  23: AE
--  OUTPUT:  1 ab 1 bad 1 abc null 1 abc

--  TEST: run -gnatX0 -gnata -gnatVa
--  VALGRIND
--  OUTPUT:  1: CE
--  OUTPUT:  2: CE
--  OUTPUT:  3: 1 abc predicate 1
--  OUTPUT:  4: AE
--  OUTPUT:  5: CE
--  OUTPUT:  6: 1 abc predicate 0
--  OUTPUT:  7: CE
--  OUTPUT:  8: AE
--  OUTPUT:  9: CE
--  OUTPUT:  10: 1 predicate 0
--  OUTPUT:  11: AE
--  OUTPUT:  12: CE
--  OUTPUT:  13: CE
--  OUTPUT:  14: 1 abc predicate 1
--  OUTPUT:  15: 1 cde 1 cde predicate 0
--  OUTPUT:  16: 1 cde predicate 1
--  OUTPUT:  17: CE
--  OUTPUT:  18: 1 cde predicate
--  OUTPUT:  19: 1 abc
--  OUTPUT:  20: CE
--  OUTPUT:  21: 1 abc
--  OUTPUT:  22: 1 cde predicate
--  OUTPUT:  23: AE
--  OUTPUT:  1 ab 1 bad 1 abc null 1 abc
