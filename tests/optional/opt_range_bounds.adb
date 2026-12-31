--  Optional objects as the bounds of a range: their values are used, and null
--  raises Constraint_Error

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Range_Bounds is
   subtype P is Integer range 1 .. 10;
   subtype O is null or P;
   N : O;
   F : O := 3;
   L : O := 5;

   generic
      with procedure T;
   procedure Try (S : String);
   procedure Try (S : String) is
   begin
      T;
      Put_Line (S & ": ok");
   exception
      when Constraint_Error => Put_Line (S & ": constraint");
   end Try;

   procedure N1 is X : P range N .. N; begin X := 3; end N1;
   procedure N2 is X : O range N .. N; begin X := null; end N2;
   procedure N3 is X : not null O range N .. N; begin X := 3; end N3;
   procedure N4 is X : null or P range N .. N; begin X := null; end N4;
   procedure N5 is X : P range F .. N; begin X := 3; end N5;
   procedure V1 is X : P range F .. L; begin X := 5; end V1;
   procedure V2 is X : O range F .. L; begin X := 5; X := null; end V2;
   procedure V3 is X : not null O range F .. L; begin X := 3; end V3;
   procedure V4 is X : null or P range F .. L; begin X := 4; end V4;
   procedure W1 is X : P range F .. L; begin X := 6; end W1;
   procedure W2 is X : O range F .. L; begin X := 6; end W2;
   procedure W3 is X : not null O range F .. L; begin X := 2; end W3;
   procedure W4 is X : null or P range F .. L; begin X := 2; end W4;
   procedure T1 is new Try (N1);
   procedure T2 is new Try (N2);
   procedure T3 is new Try (N3);
   procedure T4 is new Try (N4);
   procedure T5 is new Try (N5);
   procedure T6 is new Try (V1);
   procedure T7 is new Try (V2);
   procedure T8 is new Try (V3);
   procedure T9 is new Try (V4);
   procedure U1 is new Try (W1);
   procedure U2 is new Try (W2);
   procedure U3 is new Try (W3);
   procedure U4 is new Try (W4);
begin
   T1 ("null, P");
   T2 ("null, O");
   T3 ("null, not null O");
   T4 ("null, null or P");
   T5 ("null, upper");
   T6 ("P");
   T7 ("O");
   T8 ("not null O");
   T9 ("null or P");
   U1 ("out, P");
   U2 ("out, O");
   U3 ("out, not null O");
   U4 ("out, null or P");
end Opt_Range_Bounds;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: null, P: constraint
--  OUTPUT: null, O: constraint
--  OUTPUT: null, not null O: constraint
--  OUTPUT: null, null or P: constraint
--  OUTPUT: null, upper: constraint
--  OUTPUT: P: ok
--  OUTPUT: O: ok
--  OUTPUT: not null O: ok
--  OUTPUT: null or P: ok
--  OUTPUT: out, P: constraint
--  OUTPUT: out, O: constraint
--  OUTPUT: out, not null O: constraint
--  OUTPUT: out, null or P: constraint

--  TEST: run -gnatX0 -gnatws -O2
--  OUTPUT: null, P: constraint
--  OUTPUT: null, O: constraint
--  OUTPUT: null, not null O: constraint
--  OUTPUT: null, null or P: constraint
--  OUTPUT: null, upper: constraint
--  OUTPUT: P: ok
--  OUTPUT: O: ok
--  OUTPUT: not null O: ok
--  OUTPUT: null or P: ok
--  OUTPUT: out, P: constraint
--  OUTPUT: out, O: constraint
--  OUTPUT: out, not null O: constraint
--  OUTPUT: out, null or P: constraint
