--  Derivation from a formal type in the body of a generic unit, where the
--  actual is null or T, T composite: rejected in the instance (see
--  opt_derive_reject.adb). The other actuals are accepted.

procedure Opt_Derive_Reject_Inst is
   type R is record C : Integer; end record;
   subtype Opt is null or R;
   subtype Opt2 is Opt;

   generic
      type T is private;
   package G is
      procedure Proc;
   end G;
   package body G is
      type D is new T;
      procedure Proc is
         X : D;
         pragma Unreferenced (X);
      begin
         null;
      end Proc;
   end G;

   --  A formal derived type is its actual, and is accepted here (see
   --  opt_derive_formal.adb)

   generic
      type F is new Opt;
   package Gf is
      X : F;
   end Gf;
   package If1 is new Gf (Opt);
   package If2 is new Gf (Opt2);

   type Has_Opt is record O : Opt; end record;

   package I1 is new G (R);
   package I2 is new G (Has_Opt);
   package I3 is new G (Integer);
   package I4 is new G (Opt);
   package I5 is new G (Opt2);
begin
   I1.Proc;
   I4.Proc;
end Opt_Derive_Reject_Inst;

--  TEST: error -gnatX0
--  EXPECT: opt_derive_reject_inst.adb:41:04: error: instantiation error at line 16
--  EXPECT: opt_derive_reject_inst.adb:41:04: error: derivation from "T" is not yet supported
--  EXPECT: opt_derive_reject_inst.adb:41:04: error: its objects would share the value of the optional object
--  ERRORS: 3
