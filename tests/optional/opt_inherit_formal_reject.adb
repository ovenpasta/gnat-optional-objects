--  The subprograms of R inherited by a generic formal type T derived from R
--  keep null or R.

--  TEST: error -gnatX0 -gnata
--  WITH: support/opt_inherit_m.ads support/opt_inherit_m.adb
--  ERRORS: 2
--  EXPECT: expected type null or "R"
--  EXPECT: found type null or "T"

with Opt_Inherit_M;
procedure Opt_Inherit_Formal_Reject is
   generic
      type T is new Opt_Inherit_M.R;
   procedure Fd (V : in out T);
   procedure Fd (V : in out T) is
      X : null or T := V;
   begin
      B (V, X);
   end Fd;
   type D is new Opt_Inherit_M.R;
   procedure Fdi is new Fd (D);
begin
   null;
end Opt_Inherit_Formal_Reject;
