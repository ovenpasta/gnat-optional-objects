--  The name of an optional object passed to an inherited subprogram, whose
--  value is checked after the call, is evaluated once.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT:  5
--  OUTPUT: n 2
--  OUTPUT:  5
--  OUTPUT: n 4
--  OUTPUT:  6
--  OUTPUT: n 6
--  OUTPUT:  6
--  OUTPUT: n 8
--  OUTPUT: AE 9
--  OUTPUT: AE 10
--  OUTPUT:  5
--  OUTPUT:  6

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT:  5
--  OUTPUT: n 2
--  OUTPUT:  5
--  OUTPUT: n 4
--  OUTPUT:  6
--  OUTPUT: n 6
--  OUTPUT:  6
--  OUTPUT: n 8
--  OUTPUT: AE 9
--  OUTPUT: AE 10
--  OUTPUT:  5
--  OUTPUT:  6

--  TEST: run -gnatX0 -gnatVa -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT:  5
--  OUTPUT: n 2
--  OUTPUT:  5
--  OUTPUT: n 4
--  OUTPUT:  6
--  OUTPUT: n 6
--  OUTPUT:  6
--  OUTPUT: n 8
--  OUTPUT: AE 9
--  OUTPUT: AE 10
--  OUTPUT:  5
--  OUTPUT:  6

with Ada.Text_IO; use Ada.Text_IO; with Ada.Assertions;
procedure Opt_Inherit_Once is
   package P is
      type R is record K : Integer := 1; end record;
      procedure Set (X : in out null or R; K : Integer);
      procedure Look (X : null or R);
      type I is range 0 .. 100;
      procedure Set (X : in out null or I; K : Integer);
      procedure Look (X : null or I);
   end P;
   package body P is
      procedure Set (X : in out null or R;
      K : Integer) is begin X := R'(K => K); end;
      procedure Look (X : null or R) is begin Put_Line (X.K'Image); end;
      procedure Set (X : in out null or I; K : Integer) is begin X := I (K);
      end;
      procedure Look (X : null or I) is begin Put_Line (if X = null then
         "null" else I'(X)'Image); end;
   end P;
   type D is new P.R with Dynamic_Predicate => D.K < 10;
   type J is new P.I range 0 .. 50 with Dynamic_Predicate => J < 10;
   type A is array (1 .. 3) of null or D;
   type B is array (1 .. 3) of null or J;
   type Rec is record X : A; Y : B; end record;
   N : Integer := 0;
   function Ix return Integer is begin N := N + 1; return 2; end;
   X : A := (others => D'(K => 2)); Y : B := (others => 2);
   O : null or Rec := Rec'(X, Y);
begin
   Set (X (Ix), 5); Look (X (Ix)); Put_Line ("n" & N'Image);
   Set (Y (Ix), 5); Look (Y (Ix)); Put_Line ("n" & N'Image);
   Set (O.X (Ix), 6); Look (O.X (Ix)); Put_Line ("n" & N'Image);
   Set (O.Y (Ix), 6); Look (O.Y (Ix)); Put_Line ("n" & N'Image);
   begin Set (X (Ix), 15);
   exception when Ada.Assertions.Assertion_Error => Put_Line ("AE" &
      N'Image); end;
   begin Set (O.Y (Ix), 15);
   exception when Ada.Assertions.Assertion_Error => Put_Line ("AE" &
      N'Image); end;
   Look (Y (2)); Look (O.Y (2));
end Opt_Inherit_Once;
