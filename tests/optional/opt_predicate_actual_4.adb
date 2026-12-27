--  The callee changes a variable in the name of an actual that is the value
--  of an optional object: the predicate is checked for the object that was
--  passed, and the name is evaluated once.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: A (I) 500 AE
--  OUTPUT: A (I) 5 ok
--  OUTPUT: N (I) (I) 5 ok
--  OUTPUT: N (I) (I) 500 AE
--  OUTPUT: P (I).C 5 ok
--  OUTPUT: P (I).C 500 AE
--  OUTPUT: A (Next) ok
--  OUTPUT:  1
--  OUTPUT: N (Next) (Next) ok
--  OUTPUT:  2
--  OUTPUT: A (3) CE

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: A (I) 500 AE
--  OUTPUT: A (I) 5 ok
--  OUTPUT: N (I) (I) 5 ok
--  OUTPUT: N (I) (I) 500 AE
--  OUTPUT: P (I).C 5 ok
--  OUTPUT: P (I).C 500 AE
--  OUTPUT: A (Next) ok
--  OUTPUT:  1
--  OUTPUT: N (Next) (Next) ok
--  OUTPUT:  2
--  OUTPUT: A (3) CE

--  TEST: run -gnatX0 -gnatVa -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: A (I) 500 AE
--  OUTPUT: A (I) 5 ok
--  OUTPUT: N (I) (I) 5 ok
--  OUTPUT: N (I) (I) 500 AE
--  OUTPUT: P (I).C 5 ok
--  OUTPUT: P (I).C 500 AE
--  OUTPUT: A (Next) ok
--  OUTPUT:  1
--  OUTPUT: N (Next) (Next) ok
--  OUTPUT:  2
--  OUTPUT: A (3) CE

with Ada.Text_IO; use Ada.Text_IO; with Ada.Assertions;
with Ada.Unchecked_Deallocation;
procedure Opt_Predicate_Actual_4 is
   type R is record K, L : Integer := 0;
   end record with Dynamic_Predicate => R.K < 100;
   I : Integer := 1;
   Calls : Natural := 0;
   function Next return Integer is begin Calls := Calls + 1; return Calls; end;
   procedure Set (X : in out R; K : Integer) is begin X.K := K; I := I + 1;
   end;
   type Arr is array (1 .. 3) of null or R;
   type Nest is array (1 .. 3) of null or Arr;
   type Box is record C : null or R; end record;
   type Ptr is access Box;
   procedure Free is new Ada.Unchecked_Deallocation (Box, Ptr);
   type Rows is array (1 .. 3) of Ptr;
   A : Arr := (R'(1, 1), R'(1, 1), null);
   N : Nest := (A, null, null);
   P : Rows := (new Box'(C => R'(1, 1)), new Box'(C => null), null);
   generic with procedure X; procedure Try (S : String);
   procedure Try (S : String) is
   begin I := 1; Calls := 0; X; Put_Line (S & " ok");
   exception when Constraint_Error => Put_Line (S & " CE");
     when Ada.Assertions.Assertion_Error => Put_Line (S & " AE"); end;
   procedure Opt_Inherit_D is begin Set (A (I), 500); end;
   procedure T1 is new Try (Opt_Inherit_D);
   procedure P2 is begin I := 2; Set (A (I), 5); end;
   procedure T2 is new Try (P2);
   procedure P3 is begin Set (N (I) (I), 5); end; procedure T3 is new Try (P3);
   procedure P4 is begin Set (N (I) (I), 500); end;
   procedure T4 is new Try (P4);
   procedure P5 is begin Set (P (I).C, 5); end; procedure T5 is new Try (P5);
   procedure P6 is begin Set (P (I).C, 500); end; procedure T6 is new Try (P6);
   procedure P7 is begin Set (A (Next), 5); end; procedure T7 is new Try (P7);
   procedure P8 is begin Set (N (Next) (Next), 5); end;
   procedure T8 is new Try (P8);
   procedure P9 is begin Set (A (3), 5); end; procedure T9 is new Try (P9);
begin
   T1 ("A (I) 500"); A (1) := R'(1, 1); T2 ("A (I) 5"); T3 ("N (I) (I) 5");
   T4 ("N (I) (I) 500");
   T5 ("P (I).C 5"); T6 ("P (I).C 500"); T7 ("A (Next)");
   Put_Line (Calls'Image);
   T8 ("N (Next) (Next)"); Put_Line (Calls'Image); T9 ("A (3)");
   Free (P (1)); Free (P (2));
end Opt_Predicate_Actual_4;
