--  Rejected uses of "S range A .. B", S being a subtype that includes null

procedure Opt_Constr_Reject is
   type Color is (Red, Green, Blue);
   type Real is digits 6;
   subtype Opt_Int is null or Integer;
   subtype Opt_Color is null or Color;
   subtype Opt_Real is null or Real;
   subtype Opt_Str is null or String;
   package P is
      type Priv is private;
   private
      type Priv is range 1 .. 10;
   end P;
   subtype Opt_Priv is null or P.Priv;
   type Der is new Opt_Int;

   --  Constraint of another kind, or of another type (B4 is legal)

   B1 : Opt_Int digits 5;
   B2 : Opt_Real delta 0.5;
   B3 : Opt_Int (1 .. 5);
   B4 : Opt_Str (1 .. 5);
   B5 : Opt_Str range 1 .. 5;
   B6 : Opt_Int range Red .. Green;
   B8 : Opt_Priv range 1 .. 5;
   B7 : Opt_Color range 1 .. 2;

   --  The subtype includes null already

   C1 : null or Opt_Int range 1 .. 5;
   subtype One_5 is Opt_Int range 1 .. 5;
   C2 : null or One_5;

   --  Not supported

   D1 : Der range 1 .. 5;                                         --  OK
   type D2 is new Opt_Int range 1 .. 5;                           --  OK
   type D3 is new One_5 range 1 .. 3;                             --  OK
   type D4 is access Opt_Int range 1 .. 5;
   type D5 (N : Integer) is record
      C : Opt_Int range 1 .. N;
   end record;
   protected D6 is
   private
      C : Opt_Int range 1 .. 5;
   end D6;
   protected body D6 is
   end D6;
   function D7 return Opt_Int is
   begin
      return R : Opt_Int range 1 .. 5 do
         null;
      end return;
   end D7;
   type D8 is access Opt_Int;
   D9 : D8 := new Opt_Int range 1 .. 5;

   --  A subtype that includes null is not a discrete subtype definition

   type E1 is array (Opt_Int range 1 .. 5) of Integer;
   E2 : E1;
   E3 : Integer;

   --  Static matching

   type F1 is array (1 .. 2) of Opt_Int range 1 .. 5;
   type F2 is array (1 .. 2) of Opt_Int range 1 .. 6;
   type F3 is array (1 .. 2) of null or Integer range 1 .. 5;
   type F4 is array (1 .. 2) of not null Opt_Int range 1 .. 5;
   V1 : F1;
   V2 : F2 := F2 (V1);
   V3 : F3 := F3 (V1);
   V4 : F4 := F4 (V1);
   procedure F5 (X : One_5);
   procedure F5 (X : Opt_Int) is null;
begin
   for I in Opt_Int range 1 .. 5 loop
      E3 := 1;
   end loop;
   case E3 is
      when Opt_Int range 1 .. 5 => null;
      when others => null;
   end case;
   for X : Opt_Int range 1 .. 6 of V1 loop
      null;
   end loop;
end Opt_Constr_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_constr_reject.adb:20:17: error: incorrect constraint for this kind of type
--  EXPECT: opt_constr_reject.adb:21:18: error: incorrect constraint for this kind of type
--  EXPECT: opt_constr_reject.adb:22:17: error: invalid constraint: type has no discriminant
--  NOT-EXPECT: opt_constr_reject.adb:23:
--  EXPECT: opt_constr_reject.adb:24:09: error: constraint is not yet supported for an optional subtype whose type is not scalar
--  EXPECT: opt_constr_reject.adb:25:27: error: expected type "Standard.Integer"
--  EXPECT: opt_constr_reject.adb:25:27: error: found type "Color" defined at line 4
--  EXPECT: opt_constr_reject.adb:26:09: error: constraint is not yet supported for an optional subtype whose type is not scalar
--  EXPECT: opt_constr_reject.adb:27:27: error: expected type "Color" defined at line 4
--  EXPECT: opt_constr_reject.adb:27:27: error: found type universal integer
--  EXPECT: opt_constr_reject.adb:31:17: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_constr_reject.adb:33:17: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_constr_reject.adb:40:22: error: constraint of an optional subtype is not yet supported in this context
--  EXPECT: opt_constr_reject.adb:42:11: error: constraint of a scalar component cannot depend on a component or discriminant
--  EXPECT: opt_constr_reject.adb:46:11: error: null inclusion is not yet supported for components of protected types
--  EXPECT: opt_constr_reject.adb:52:18: error: constraint of an optional subtype is not yet supported in this context
--  EXPECT: opt_constr_reject.adb:57:19: error: constraint of an optional subtype is not yet supported in this context
--  EXPECT: opt_constr_reject.adb:61:22: error: discrete type required for range
--  EXPECT: opt_constr_reject.adb:72:19: error: component subtypes must statically match
--  EXPECT: opt_constr_reject.adb:74:19: error: incompatible component types for array conversion
--  EXPECT: opt_constr_reject.adb:76:14: error: not fully conformant with declaration at line 75
--  EXPECT: opt_constr_reject.adb:76:14: error: type of "X" does not match
--  EXPECT: opt_constr_reject.adb:78:13: error: discrete type required for range
--  EXPECT: opt_constr_reject.adb:82:12: error: expect subtype of type "Standard.Integer"
--  EXPECT: opt_constr_reject.adb:85:12: error: subtype indication does not match component type null or subtype of "Integer"
--  ERRORS: 24
