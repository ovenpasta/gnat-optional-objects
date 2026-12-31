--  In a generic unit with a formal type T derived from R, the subprograms of
--  R are inherited as if null or R were another type, also if they are
--  inherited with null or D by the actual.

--  TEST: run -gnatX0
--  WITH: support/opt_inherit_m.ads support/opt_inherit_m.adb
--  VALGRIND
--  OUTPUT: BFALSE
--  OUTPUT:  5
--  OUTPUT: BFALSE
--  OUTPUT:  6
--  OUTPUT: BFALSE
--  OUTPUT:  6
--  OUTPUT: BFALSE
--  OUTPUT:  7
--  OUTPUT: BFALSE
--  OUTPUT:  8
--  OUTPUT: BFALSE
--  OUTPUT:  8
--  OUTPUT: BFALSE
--  OUTPUT:  7
--  OUTPUT: BFALSE
--  OUTPUT:  8
--  OUTPUT: BFALSE
--  OUTPUT:  8

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_inherit_m.ads support/opt_inherit_m.adb
--  VALGRIND
--  OUTPUT: BFALSE
--  OUTPUT:  5
--  OUTPUT: BFALSE
--  OUTPUT:  6
--  OUTPUT: BFALSE
--  OUTPUT:  6
--  OUTPUT: BFALSE
--  OUTPUT:  7
--  OUTPUT: BFALSE
--  OUTPUT:  8
--  OUTPUT: BFALSE
--  OUTPUT:  8
--  OUTPUT: BFALSE
--  OUTPUT:  7
--  OUTPUT: BFALSE
--  OUTPUT:  8
--  OUTPUT: BFALSE
--  OUTPUT:  8

--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_inherit_m.ads support/opt_inherit_m.adb
--  VALGRIND
--  OUTPUT: BFALSE
--  OUTPUT:  5
--  OUTPUT: BFALSE
--  OUTPUT:  6
--  OUTPUT: BFALSE
--  OUTPUT:  6
--  OUTPUT: BFALSE
--  OUTPUT:  7
--  OUTPUT: BFALSE
--  OUTPUT:  8
--  OUTPUT: BFALSE
--  OUTPUT:  8
--  OUTPUT: BFALSE
--  OUTPUT:  7
--  OUTPUT: BFALSE
--  OUTPUT:  8
--  OUTPUT: BFALSE
--  OUTPUT:  8

with Opt_Inherit_M;
procedure Opt_Inherit_Formal is
   generic
      type T is new Opt_Inherit_M.R;
   procedure Fd (V : in out T);
   procedure Fd (V : in out T) is
      X : null or Opt_Inherit_M.R := Opt_Inherit_M.R (V);
   begin
      B (V, X); C (V, X); B (V, X); X := G (V); B (V, X);
   end Fd;
   type D is new Opt_Inherit_M.R;
   procedure Fdi is new Fd (D);
   procedure Fdp is new Fd (Opt_Inherit_M.R);
   type D3 is new D;
   overriding procedure B (X : D3;
   Y : null or D3) is begin raise Program_Error; end;
   procedure Fdj is new Fd (D3);
   X : D := (K => 5);
   Y : Opt_Inherit_M.R := (K => 7);
   Z : D3 := (K => 7);
begin
   Fdi (X); Fdp (Y); Fdj (Z);
end Opt_Inherit_Formal;
