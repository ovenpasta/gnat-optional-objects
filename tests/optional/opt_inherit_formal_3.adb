--  In an instance, the actual of a formal type T derived from R overrides a
--  subprogram with null or R: T and a type derived from it have the
--  subprogram of R (RM 12.5.1(21)).

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: P.Mix 2 200
--  OUTPUT:  2
--  OUTPUT: P.Mix 2 200
--  OUTPUT:  2

--  TEST: run -gnatX0 -O2 -gnatn
--  VALGRIND
--  OUTPUT: P.Mix 2 200
--  OUTPUT:  2
--  OUTPUT: P.Mix 2 200
--  OUTPUT:  2

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: P.Mix 2 200
--  OUTPUT:  2
--  OUTPUT: P.Mix 2 200
--  OUTPUT:  2

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Inherit_Formal_3 is
   package P is
     type R is record K, L : Integer := 0; end record;
     procedure Mix (X : R; Y : in out null or R);
   end P;
   package body P is
     procedure Mix (X : R;
     Y : in out null or R) is begin Put_Line ("P.Mix" & X.K'Image &
        Y.K'Image); Y := X; end;
   end P;
   package Q is
     type D is new P.R;
     procedure Mix (X : D; Y : in out null or D);
   end Q;
   package body Q is
     procedure Mix (X : D;
     Y : in out null or D) is begin Put_Line ("Q.Mix" & X.K'Image &
        Y.K'Image); Y := X; end;
   end Q;
   generic type T is new P.R; package G is procedure Go (X : T; K : Integer);
   end G;
   package body G is
     procedure Go (X : T; K : Integer) is Y : null or P.R := P.R'(K, K);
     begin Mix (X, Y); Put_Line (Y.K'Image); end; end G;
   generic type T is new P.R; package H is procedure Go (X : T; K : Integer);
   type E is new T; end H;
   package body H is
     procedure Go (X : T; K : Integer) is Y : null or P.R := P.R'(K, K);
     begin Mix (E (X), Y); Put_Line (Y.K'Image); end; end H;
   package G2 is new G (Q.D);
   package H2 is new H (Q.D);
begin
   G2.Go ((2, 2), 200);
   H2.Go ((2, 2), 200);
end;
