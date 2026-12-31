--  The access attribute of a subprogram that a formal derived type inherits
--  with its null inclusions removed (see opt_formal_op) is not supported: the
--  profile of the subprogram that would be called is another one.

--  TEST: error -gnatX0
--  WITH: support/opt_formal_op_p.ads support/opt_formal_op_p.adb
--  EXPECT: access to inherited subprogram "F" is not yet supported
--  EXPECT: its profile has null inclusions

with Opt_Formal_Op_P;
procedure Opt_Formal_Op_Access is
   generic
      type T is new Opt_Formal_Op_P.K;
   package H is
      type A is access function (X : T) return T;
      V : A;
   end H;

   package body H is
   begin
      V := F'Access;
   end H;

   package I is new H (Opt_Formal_Op_P.K);
begin
   null;
end Opt_Formal_Op_Access;
