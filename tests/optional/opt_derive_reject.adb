--  Derivation from null or T, T composite, is rejected: the derived type would
--  be a record with the same pointer, copied without a new block for the value,
--  and an object would read the value of another one after its release.

procedure Opt_Derive_Reject is
   type R is record C : Integer; end record;
   subtype Opt is null or R;
   subtype Opt2 is Opt;
   subtype Str is null or String;
   type Shape is tagged record C : Integer; end record;
   subtype Osh is null or Shape;

   type D1 is new Opt;
   type D2 is new Opt2;
   type D3 is new Str;
   type D4 is new Str (1 .. 3);
   type D5 is new Opt with record E : Integer; end record;
   type D6 is new Osh with null record;
   type D7 is new Osh with record N : Integer; end record;

   package P is
      type Priv is private;
      type Inc;
      type Acc is access Inc;
      type Inc is new Opt2;
   private
      type Priv is new Opt;
   end P;

   generic
   package G is
      type D is new Opt;
   end G;

   --  The actual of a formal type

   generic
      type T is private;
   package Gt is
      type D is new T;
   end Gt;
   package It is new Gt (Opt);
   package Is2 is new Gt (Integer);

   --  A formal derived type is its actual, not a new type; H is one

   generic
      type F is new Opt;
   package Gf is
      type H is new F;
   end Gf;
   package If1 is new Gf (Opt);

   --  No other error for the objects of the types above

   X, Y1 : D1;
   Y : P.Priv;
begin
   X := Y1;
end Opt_Derive_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_derive_reject.adb:13:19: error: derivation from "Opt" is not yet supported
--  EXPECT: opt_derive_reject.adb:13:19: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:14:19: error: derivation from "Opt2" is not yet supported
--  EXPECT: opt_derive_reject.adb:14:19: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:15:19: error: derivation from "Str" is not yet supported
--  EXPECT: opt_derive_reject.adb:15:19: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:16:19: error: derivation from "Str" is not yet supported
--  EXPECT: opt_derive_reject.adb:16:19: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:17:19: error: derivation from "Opt" is not yet supported
--  EXPECT: opt_derive_reject.adb:17:19: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:18:19: error: derivation from "Osh" is not yet supported
--  EXPECT: opt_derive_reject.adb:18:19: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:19:19: error: derivation from "Osh" is not yet supported
--  EXPECT: opt_derive_reject.adb:19:19: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:25:23: error: derivation from "Opt2" is not yet supported
--  EXPECT: opt_derive_reject.adb:25:23: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:27:24: error: derivation from "Opt" is not yet supported
--  EXPECT: opt_derive_reject.adb:27:24: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:32:21: error: derivation from "Opt" is not yet supported
--  EXPECT: opt_derive_reject.adb:32:21: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:42:04: error: instantiation error at line 40
--  EXPECT: opt_derive_reject.adb:42:04: error: derivation from "T" is not yet supported
--  EXPECT: opt_derive_reject.adb:42:04: error: its objects would share the value of the optional object
--  EXPECT: opt_derive_reject.adb:52:04: error: instantiation error at line 50
--  EXPECT: opt_derive_reject.adb:52:04: error: derivation from "F" is not yet supported
--  EXPECT: opt_derive_reject.adb:52:04: error: its objects would share the value of the optional object
--  ERRORS: 26
