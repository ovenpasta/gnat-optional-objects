--  Rejected uses of "not null S", S being any subtype

with Ada.Containers;
procedure Opt_Not_Null_Reject is
   subtype Opt_Int is null or Integer;
   subtype Opt_Nat is null or Natural;
   subtype Req_Int is not null Opt_Int;
   type Rec is record
      C : Integer;
   end record;
   subtype Opt_Rec is null or Rec;
   subtype Opt_Str is null or String;
   package P is
      type Priv is private;
   private
      type Priv is range 1 .. 10;
   end P;
   subtype Opt_Priv is null or P.Priv;
   type Der is new Opt_Int;
   type Acc is access Integer;

   --  S excludes null

   A1 : not null Integer := 1;
   A2 : not null Req_Int := 1;
   subtype A3 is not null Natural;
   type A4 is array (1 .. 2) of not null Integer;
   type A5 is record
      C : not null Integer;
   end record;
   procedure A6 (X : not null Integer) is null;
   function A7 return not null Integer is (1);
   type A8 is new not null Integer;
   type A9 is access function return not null Req_Int;
   A10 : not null Integer range 1 .. 10 := 1;
   subtype A11 is not null Req_Int range 1 .. 10;
   A12 : not null Acc range 1 .. 10;
   function A13 (X : not null Integer) return Integer is (X);

   --  S includes null

   B1 : null or Opt_Int;

   --  S is not supported

   C1 : not null Opt_Rec := (C => 1);
   C2 : not null Opt_Str := "abc";
   procedure C3 (X : not null Opt_Rec) is null;
   function C4 return not null Opt_Priv;
   C5 : not null Der := 1;                                        --  OK
   type C6 is new not null Opt_Rec;

   --  The construct is not supported

   type D1 (D : not null Opt_Int) is null record;
   V  : Opt_Int := 1;
   I  : Integer := 1;
   D2 : not null Opt_Int renames V;
   D3 : not null Opt_Int renames I;
   generic
      D4 : not null Opt_Int;
      D5 : in out not null Opt_Int;
   package G is
   end G;
   D6 : Acc := new not null Opt_Int'(1);
   type D8 is access not null Opt_Int;

   --  Conformance and static matching

   procedure E1 (X : not null Opt_Int);
   procedure E1 (X : Natural) is null;
   type E2 is access procedure (X : not null Opt_Nat);
   procedure E3 (X : Integer) is null;
   procedure E4 (X : Opt_Nat) is null;
   E5 : E2 := E3'Access;
   E6 : E2 := E4'Access;
   E7 : aliased not null Opt_Int := 1;
   E8 : access Opt_Int := E7'Access;
   function E9 return Opt_Int is
   begin
      return R : not null Opt_Int := 1 do
         null;
      end return;
   end E9;
   package H is
      E10 : constant not null Opt_Int;
   private
      E10 : constant Opt_Int := 1;
   end H;

   --  A null value

   F1 : not null Opt_Int := null;
   procedure F2 (X : not null Opt_Int) is null;
   procedure F3 (X : in out Opt_Int) is null;
begin
   F2 (null);
   E7 := null;
   F3 (E7);
end Opt_Not_Null_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_not_null_reject.adb:24:18: error: "not null" only allowed for an access type
--  EXPECT: opt_not_null_reject.adb:25:18: error: "not null" only allowed for an access type
--  EXPECT: opt_not_null_reject.adb:26:27: error: "not null" only allowed for an access type
--  EXPECT: opt_not_null_reject.adb:27:42: error: "not null" only allowed for an access type
--  EXPECT: opt_not_null_reject.adb:29:20: error: "not null" only allowed for an access type
--  EXPECT: opt_not_null_reject.adb:31:18: error: "not null" allowed only for an access type
--  EXPECT: opt_not_null_reject.adb:32:32: error: "not null" allowed only for an access type
--  EXPECT: opt_not_null_reject.adb:33:04: error: null exclusion can only apply to an access type
--  EXPECT: opt_not_null_reject.adb:35:27: error: "not null" not allowed if constraint given
--  EXPECT: opt_not_null_reject.adb:36:36: error: "not null" not allowed if constraint given
--  EXPECT: opt_not_null_reject.adb:37:23: error: "not null" not allowed if constraint given
--  EXPECT: opt_not_null_reject.adb:37:23: error: incorrect constraint for this kind of type
--  EXPECT: opt_not_null_reject.adb:38:18: error: "not null" allowed only for an access type
--  EXPECT: opt_not_null_reject.adb:42:17: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_not_null_reject.adb:46:18: error: "not null" is not yet supported for an optional subtype whose type is not scalar
--  EXPECT: opt_not_null_reject.adb:47:18: error: "not null" is not yet supported for an optional subtype whose type is not scalar
--  EXPECT: opt_not_null_reject.adb:48:31: error: "not null" is not yet supported for an optional subtype whose type is not scalar
--  EXPECT: opt_not_null_reject.adb:49:32: error: "not null" is not yet supported for an optional subtype whose type is not scalar
--  EXPECT: opt_not_null_reject.adb:51:28: error: "not null" is not yet supported for an optional subtype whose type is not scalar
--  EXPECT: opt_not_null_reject.adb:55:26: error: "not null" is not yet supported for an optional subtype in this context
--  EXPECT: opt_not_null_reject.adb:58:18: error: "not null" is not yet supported for an optional subtype in this context
--  EXPECT: opt_not_null_reject.adb:59:18: error: "not null" is not yet supported for an optional subtype in this context
--  EXPECT: opt_not_null_reject.adb:61:21: error: "not null" is not yet supported for an optional subtype in this context
--  EXPECT: opt_not_null_reject.adb:62:28: error: "not null" is not yet supported for an optional subtype in this context
--  EXPECT: opt_not_null_reject.adb:65:29: error: "not null" is not yet supported for an optional subtype in this context
--  EXPECT: opt_not_null_reject.adb:66:31: error: "not null" is not yet supported for an optional subtype in this context
--  EXPECT: opt_not_null_reject.adb:71:14: error: not fully conformant with declaration at line 70
--  EXPECT: opt_not_null_reject.adb:71:14: error: type of "X" does not match
--  EXPECT: opt_not_null_reject.adb:75:15: error: not subtype conformant with declaration at line 72
--  EXPECT: opt_not_null_reject.adb:75:15: error: type of "X" does not match
--  EXPECT: opt_not_null_reject.adb:76:17: error: expected type "E2" defined at line 72
--  EXPECT: opt_not_null_reject.adb:76:17: error: found type access to procedure "E4" defined at line 76
--  EXPECT: opt_not_null_reject.adb:78:29: error: expected an access type with designated type "Opt_Int" defined at line 5
--  EXPECT: opt_not_null_reject.adb:78:29: error: found an access type with designated type "Standard.Integer"
--  EXPECT: opt_not_null_reject.adb:81:27: error: wrong type for return_subtype_indication
--  EXPECT: opt_not_null_reject.adb:88:07: error: type does not match declaration at line 86
--  EXPECT: opt_not_null_reject.adb:93:29: error: expected type "Standard.Integer"
--  EXPECT: opt_not_null_reject.adb:93:29: error: found type universal access
--  EXPECT: opt_not_null_reject.adb:97:08: error: expected type "Standard.Integer"
--  EXPECT: opt_not_null_reject.adb:97:08: error: found type universal access
--  EXPECT: opt_not_null_reject.adb:98:10: error: expected type "Standard.Integer"
--  EXPECT: opt_not_null_reject.adb:98:10: error: found type universal access
--  EXPECT: opt_not_null_reject.adb:99:08: error: expected type "Opt_Int" defined at line 5
--  EXPECT: opt_not_null_reject.adb:99:08: error: found type "Standard.Integer"
--  ERRORS: 44
