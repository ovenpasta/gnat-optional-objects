--  Derivation from an optional scalar subtype: what is not legal, and the
--  forms that are not supported yet

procedure Opt_Derive_Scalar_Reject is
   type T is null or range 1 .. 100;
   subtype S is null or Integer;
   procedure Take (X : not null T) is null;

   type D is new T;
   type E is new S range 1 .. 9;
   type V is new not null T;

   X : D;
   Y : E;
   Z : V := 1;
   A : T := X;                                      --  no implicit conversion
   B : D := Y;
   C : V := null;                                   --  V has no null
   G : D := 1.5;

   type Ext is new T with record C : Integer; end record;
   type Dig is new T digits 3;
   type Idx is new T (1 .. 3);

   package P is
      type Priv is private;
      type Inc;
      type Acc is access Inc;
      type Inc is new T;
   private
      type Priv is new T;
   end P;

   package body P is
   end P;

   generic
      type F1 is new T;
      type F2 is new S;
   package Gen is
   end Gen;

begin
   Z := X;
   X := Z;
   Y := "abc";
   Take (X);
end Opt_Derive_Scalar_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_derive_scalar_reject.adb:16:13: error: expected type "T" defined at line 5
--  EXPECT: opt_derive_scalar_reject.adb:16:13: error: found type "D" defined at line 9
--  EXPECT: opt_derive_scalar_reject.adb:17:13: error: expected type "D" defined at line 9
--  EXPECT: opt_derive_scalar_reject.adb:17:13: error: found type "E" defined at line 10
--  EXPECT: opt_derive_scalar_reject.adb:18:13: error: expected type "V" defined at line 11
--  EXPECT: opt_derive_scalar_reject.adb:18:13: error: found type universal access
--  EXPECT: opt_derive_scalar_reject.adb:19:13: error: expected type "D" defined at line 9
--  EXPECT: opt_derive_scalar_reject.adb:19:13: error: found type universal real
--  EXPECT: opt_derive_scalar_reject.adb:21:20: error: derivation from "T" is not yet supported
--  EXPECT: opt_derive_scalar_reject.adb:22:22: error: incorrect constraint for this kind of type
--  EXPECT: opt_derive_scalar_reject.adb:23:22: error: incorrect constraint for this kind of type
--  EXPECT: opt_derive_scalar_reject.adb:38:22: error: derivation from "T" is not yet supported
--  EXPECT: opt_derive_scalar_reject.adb:39:22: error: derivation from "S" is not yet supported
--  EXPECT: opt_derive_scalar_reject.adb:44:09: error: expected type "V" defined at line 11
--  EXPECT: opt_derive_scalar_reject.adb:44:09: error: found type "D" defined at line 9
--  EXPECT: opt_derive_scalar_reject.adb:45:09: error: expected type "D" defined at line 9
--  EXPECT: opt_derive_scalar_reject.adb:45:09: error: found type "V" defined at line 11
--  EXPECT: opt_derive_scalar_reject.adb:46:09: error: expected type "E" defined at line 10
--  EXPECT: opt_derive_scalar_reject.adb:46:09: error: found a string type
--  EXPECT: opt_derive_scalar_reject.adb:47:10: error: expected type not null "T" defined at line 5
--  EXPECT: opt_derive_scalar_reject.adb:47:10: error: found type "D" defined at line 9
--  ERRORS: 21
