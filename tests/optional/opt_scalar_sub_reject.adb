--  Rejected uses of null or S, S a scalar subtype

procedure Opt_Scalar_Sub_Reject is
   type Tiny is range 1 .. 10;
   subtype Base is Tiny'Base;
   subtype Outside is Tiny'Base range 0 .. 20;
   subtype Inside is Tiny'Base range 2 .. 3;
   A1 : null or Base;
   A2 : null or Outside;
   A3 : null or Inside;
   type D (N : Integer) is record
      C : null or Integer range 1 .. N;
   end record;
   subtype Str_3 is String (1 .. 3);
   type V (B : Boolean := True) is null record;
   subtype V_True is V (True);
   A4 : null or String (1 .. 3);
   A5 : null or Str_3;
   A6 : null or V_True;

   --  Static matching

   type Nat_Array is array (1 .. 2) of null or Natural;
   type Int_Array is array (1 .. 2) of null or Integer;
   X1 : Nat_Array;
   X2 : Int_Array := Int_Array (X1);
   type Proc is access procedure (X : null or Natural);
   procedure Int (X : null or Integer) is null;
   procedure Nat (X : null or Natural) is null;
   P1 : Proc := Int'Access;
   P2 : Proc := Nat'Access;
   procedure Conf (X : null or Natural);
   procedure Conf (X : null or Integer) is null;
   subtype Opt_Nat is null or Natural;
   subtype Opt_Int is null or Integer;
   type Acc_Int is access all Opt_Int;
   Y1 : aliased Opt_Nat;
   Y2 : Acc_Int := Y1'Access;
   procedure Alia (X : aliased in out Opt_Int) is null;

   type Rec is record
      C : null or Natural;
   end record;

   W : null or Natural;
   N : Integer;
   B : Boolean;
   R : Rec;
begin
   Alia (Y1);
   W := W'Move;
   B := W'Valid;
   N := Opt_Nat'First;
   B := W = 'c';
   W := 1.5;
end Opt_Scalar_Sub_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_scalar_sub_reject.adb:8:17: error: null inclusion is not supported for a subtype that may have values outside of its first subtype
--  EXPECT: opt_scalar_sub_reject.adb:9:17: error: null inclusion is not supported for a subtype that may have values outside of its first subtype
--  EXPECT: opt_scalar_sub_reject.adb:12:19: error: constraint of a scalar component cannot depend on a component or discriminant
--  NOT-EXPECT: opt_scalar_sub_reject.adb:17:
--  NOT-EXPECT: opt_scalar_sub_reject.adb:18:
--  NOT-EXPECT: opt_scalar_sub_reject.adb:19:
--  EXPECT: opt_scalar_sub_reject.adb:26:33: error: component subtypes must statically match
--  EXPECT: opt_scalar_sub_reject.adb:30:17: error: not subtype conformant with declaration at line 27
--  EXPECT: opt_scalar_sub_reject.adb:30:17: error: type of "X" does not match
--  EXPECT: opt_scalar_sub_reject.adb:33:14: error: not fully conformant with declaration at line 32
--  EXPECT: opt_scalar_sub_reject.adb:33:14: error: type of "X" does not match
--  EXPECT: opt_scalar_sub_reject.adb:38:20: error: object subtype must statically match designated subtype
--  EXPECT: opt_scalar_sub_reject.adb:50:10: error: untagged actual does not statically match aliased formal "X"
--  EXPECT: opt_scalar_sub_reject.adb:51:10: error: attribute "Move" is not yet supported for optional scalar objects
--  EXPECT: opt_scalar_sub_reject.adb:52:09: error: object for "Valid" attribute must be of scalar type
--  EXPECT: opt_scalar_sub_reject.adb:54:11: error: invalid operand types for operator "="
--  EXPECT: opt_scalar_sub_reject.adb:54:11: error: left operand has type null or "Standard.Natural"
--  EXPECT: opt_scalar_sub_reject.adb:54:11: error: right operand has a character type
--  EXPECT: opt_scalar_sub_reject.adb:55:09: error: expected type null or "Standard.Integer" defined in package Standard
--  EXPECT: opt_scalar_sub_reject.adb:55:09: error: found type universal real
--  NOT-EXPECT: opt_scalar_sub_reject.adb:10:
--  NOT-EXPECT: opt_scalar_sub_reject.adb:31:
--  ERRORS: 17
