--  A derived type whose representation or constraint differs from that of its
--  parent type: null and omitted defaults can be passed to the inherited
--  subprograms.

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: a 5TRUE
--  OUTPUT: a 5TRUE
--  OUTPUT:  1TRUE
--  OUTPUT:  1TRUE
--  OUTPUT: R TRUE
--  OUTPUT: U TRUE
--  OUTPUT: E null
--  OUTPUT: V TRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  VALGRIND
--  OUTPUT: a 5TRUE
--  OUTPUT: a 5TRUE
--  OUTPUT:  1TRUE
--  OUTPUT:  1TRUE
--  OUTPUT: R TRUE
--  OUTPUT: U TRUE
--  OUTPUT: E null
--  OUTPUT: V TRUE

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: a 5TRUE
--  OUTPUT: a 5TRUE
--  OUTPUT:  1TRUE
--  OUTPUT:  1TRUE
--  OUTPUT: R TRUE
--  OUTPUT: U TRUE
--  OUTPUT: E null
--  OUTPUT: V TRUE

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Inherit_Repr_Null is
   package P is
     type R is record A : Character := 'a'; K : Integer := 5; end record;
     procedure Show (X : R; Nxt : null or R := null);
     procedure Opt (X : null or R);
     type U is array (Positive range <>) of Integer;
     procedure Show (X : U; Nxt : null or U := null);
     procedure Opt (X : null or U);
     type E is (Red, Green, Blue);
     procedure Opt (X : null or E := Green);
     type V (N : Integer) is record L : Integer := N; end record;
     procedure Opt (X : null or V);
   end P;
   package body P is
     procedure Show (X : R;
     Nxt : null or R := null) is begin Put_Line (X.A & X.K'Image &
        Boolean'Image (Nxt = null)); end;
     procedure Opt (X : null or R) is begin Put_Line ("R " & Boolean'Image (X
        = null)); end;
     procedure Show (X : U;
     Nxt : null or U := null) is begin Put_Line (X (1)'Image & Boolean'Image
        (Nxt = null)); end;
     procedure Opt (X : null or U) is begin Put_Line ("U " & Boolean'Image (X
        = null)); end;
     procedure Opt (X : null or E := Green) is begin if X = null then
        Put_Line ("E null"); else Put_Line (E'Image (E'(X))); end if; end;
     procedure Opt (X : null or V) is begin Put_Line ("V " & Boolean'Image (X
        = null)); end;
   end P;
   package Q is
      type D is new P.R; for D use record K at 0 range 0 .. 31;
      A at 4 range 0 .. 7; end record;
      type C3 is new P.U (1 .. 3);
      type F is new P.E; for F use (10, 20, 30);
      type V3 is new P.V (3);
   end Q;
   use Q;
   X : D; Y : C3 := (1, 2, 3);
begin
   Show (X); Show (X, null); Show (Y); Show (Nxt => null, X => Y);
   declare subtype Od is null or D; subtype Oc is null or C3;
   subtype Of1 is null or F; subtype Ov is null or V3; begin
   Opt (Od'(null)); Opt (Oc'(null)); Opt (Of1'(null)); Opt (Ov'(null)); end;
end Opt_Inherit_Repr_Null;
