--  Constrained subtypes of null or a composite type: what is not supported

procedure Opt_Constr_Comp_Reject is
   subtype OS is null or String;
   subtype O3 is null or String (1 .. 3);

   type Drec (D : Integer) is record
      A : null or String (1 .. D);
   end record;

   subtype Pred is String (1 .. 3) with Dynamic_Predicate => Pred (1) = 'a';
   subtype O_Pred is null or Pred;

   type Der is new O3;

   protected Prot is
   private
      C : null or String (1 .. 3);
   end Prot;

   protected body Prot is
   end Prot;

   task T is
      entry E (X : in out O3);
   end T;

   task body T is
   begin
      accept E (X : in out O3);
   end T;

   Y : OS;
   Z : null or String (1 .. 4);
   type A3 is array (1 .. 2) of O3;
   type A4 is array (1 .. 2) of null or String (1 .. 4);
   U : A3;
   V : A4 := A4 (U);
begin
   T.E (Y);
end Opt_Constr_Comp_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_constr_comp_reject.adb:8:19: error: constraint of an optional component that depends on a component or discriminant is not yet supported
--  EXPECT: opt_constr_comp_reject.adb:12:30: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_constr_comp_reject.adb:14:20: error: derivation from "O3" is not yet supported
--  EXPECT: opt_constr_comp_reject.adb:18:19: error: null inclusion is not yet supported for components of protected types
--  EXPECT: opt_constr_comp_reject.adb:38:18: error: component subtypes must statically match
--  EXPECT: opt_constr_comp_reject.adb:40:09: error: actual for entry formal "X" must have the same constraint (not yet supported)
--  ERRORS: 7
