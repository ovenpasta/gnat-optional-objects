--  An optional object passed twice to an inherited subprogram, and a
--  recursive subprogram: the results are those of the subprogram of the
--  parent type.

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  9
--  OUTPUT: Xnull
--  OUTPUT: null
--  OUTPUT:  3
--  OUTPUT:  9
--  OUTPUT: Xnull
--  OUTPUT: null
--  OUTPUT:  3

--  TEST: run -gnatX0 -O2 -gnatn
--  VALGRIND
--  OUTPUT:  9
--  OUTPUT: Xnull
--  OUTPUT: null
--  OUTPUT:  3
--  OUTPUT:  9
--  OUTPUT: Xnull
--  OUTPUT: null
--  OUTPUT:  3

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT:  9
--  OUTPUT: Xnull
--  OUTPUT: null
--  OUTPUT:  3
--  OUTPUT:  9
--  OUTPUT: Xnull
--  OUTPUT: null
--  OUTPUT:  3

--  TEST: run -gnatX0 -O3
--  VALGRIND
--  OUTPUT:  9
--  OUTPUT: Xnull
--  OUTPUT: null
--  OUTPUT:  3
--  OUTPUT:  9
--  OUTPUT: Xnull
--  OUTPUT: null
--  OUTPUT:  3

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Inherit_Alias is
   package P is
      type R is record K : Integer := 1; N : Integer := 0; end record;
      procedure Clr (A : in out R; X : in out null or R);
      procedure Set (X : in out null or R; K : in out Integer);
      procedure Two (X, Y : in out null or R);
      procedure Cp (X : null or R; Y : out null or R);
      procedure Rec (X : in out null or R; N : Integer);
   end P;
   package body P is
      procedure Clr (A : in out R; X : in out null or R) is begin X := null;
      A.K := 5; end;
      procedure Set (X : in out null or R;
      K : in out Integer) is begin X := null; K := 3; end;
      procedure Two (X, Y : in out null or R) is begin X := null;
      Y := R'(9, 9); end;
      procedure Cp (X : null or R; Y : out null or R) is begin Y := null;
      if X /= null then Put_Line ("X" & X.K'Image); else Put_Line ("Xnull");
      end if; end;
      procedure Rec (X : in out null or R;
      N : Integer) is begin if N = 0 then X := null; else Rec (X, N - 1);
      X := R'(N, N); end if; end;
   end P;
   type D is new P.R;
begin
   declare
      use P;
      X : null or R := R'(1, 2);
      procedure S3 is begin Two (X, X); end;
      procedure S4 is begin Cp (X, X); end;
      procedure S5 is begin Rec (X, 3); end;
      procedure Try (P : access procedure) is
      begin X := R'(1, 2); P.all;
      Put_Line (if X = null then "null" else X.K'Image);
      exception when Program_Error => Put_Line ("PE");
      when Constraint_Error => Put_Line ("CE");
      end;
   begin  Try (S3'Access); Try (S4'Access); Try (S5'Access); end;
   declare
      X : null or D := D'(1, 2);
      procedure S3 is begin Two (X, X); end;
      procedure S4 is begin Cp (X, X); end;
      procedure S5 is begin Rec (X, 3); end;
      procedure Try (P : access procedure) is
      begin X := D'(1, 2); P.all;
      Put_Line (if X = null then "null" else X.K'Image);
      exception when Program_Error => Put_Line ("PE");
      when Constraint_Error => Put_Line ("CE");
      end;
   begin  Try (S3'Access); Try (S4'Access); Try (S5'Access); end;
end Opt_Inherit_Alias;
