--  Null inclusions that phase 2.1 does not support, or that are illegal,
--  each rejected with a precise message (one per line)

with Ada.Finalization;
with Opt_Other;

procedure Opt_Reject is
   type Rec is record
      I : Integer;
   end record;
   type Vec is array (Positive range <>) of Integer;
   type Acc is access Rec;
   type Tag is tagged null record;
   type Lim is limited record
      I : Integer;
   end record;
   type Ctrl is new Ada.Finalization.Controlled with null record;
   task type Tsk;
   protected type Prot is
      procedure P;
   end Prot;
   type Priv_Holder;
   package Pkg is
      type Priv is private;
   private
      type Priv is record
         I : Integer;
      end record;
   end Pkg;
   subtype Small is Integer range 1 .. 10;
   subtype Vec5 is Vec (1 .. 5);
   subtype Rec2 is Rec;
   subtype O is null or Rec;

   X01 : null or Integer;
   X02 : null or Small;
   X03 : null or Boolean;
   X04 : null or Acc;
   X05 : null or Tag;
   X06 : null or Tag'Class := Tag'(null record);
   X07 : null or Lim;
   X08 : null or Ctrl;
   X09 : null or Tsk;
   X10 : null or Prot;
   X11 : null or Pkg.Priv;
   X12 : null or String := "abc";
   X13 : null or Opt_Other.R;
   X14 : null or Vec (1 .. 3);
   X15 : null or String (1 .. 3);
   X16 : null or Vec5;
   X17 : null or Rec2;
   X18 : null or O;
   subtype S1 is null or Float;
   type R1 is record
      C : null or Tag;
   end record;
   type A1 is array (1 .. 2) of null or Opt_Other.R;

   --  Self reference in a tagged or limited record type

   type T2 is tagged record
      Next : null or T2;
   end record;
   type L2 is limited record
      Next : null or L2;
   end record;
   type T3 is record
      Next : null or T3'Class;
   end record;
   type C3 is record
      Next : null or C3 (5);
   end record;

   --  Incomplete type completed by an elementary type

   type Inc;
   type R4 is record
      C : null or Inc;
   end record;
   type Inc is new Integer;

   --  Component of a protected type

   protected type Prot2 is
   private
      C : null or Rec;
   end Prot2;

   type Priv_Holder is null record;
   task body Tsk is begin null; end Tsk;
   protected body Prot is
      procedure P is begin null; end P;
   end Prot;
   protected body Prot2 is
   end Prot2;
begin
   null;
end Opt_Reject;

--  TEST: error -gnatX0
--  WITH: support/opt_other.ads
--  EXPECT: opt_reject.adb:35:18: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_reject.adb:36:18: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_reject.adb:37:18: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_reject.adb:38:18: error: null inclusion is not yet supported for access types
--  NOT-EXPECT: opt_reject.adb:39:
--  EXPECT: opt_reject.adb:40:21: error: null inclusion is not yet supported for class-wide types
--  EXPECT: opt_reject.adb:41:18: error: null inclusion is not yet supported for limited types
--  NOT-EXPECT: opt_reject.adb:42:
--  EXPECT: opt_reject.adb:43:18: error: null inclusion is not yet supported for task types
--  EXPECT: opt_reject.adb:44:18: error: null inclusion is not yet supported for protected types
--  EXPECT: opt_reject.adb:48:18: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_reject.adb:49:18: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_reject.adb:50:18: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_reject.adb:51:18: error: null inclusion is not yet supported for a subtype other than a first subtype
--  EXPECT: opt_reject.adb:52:18: error: null inclusion not allowed for subtype that includes null
--  EXPECT: opt_reject.adb:53:26: error: null inclusion is not yet supported for elementary types
--  NOT-EXPECT: opt_reject.adb:55:
--  NOT-EXPECT: opt_reject.adb:62:
--  EXPECT: opt_reject.adb:65:22: error: null inclusion is not yet supported for limited types
--  EXPECT: opt_reject.adb:68:24: error: null inclusion is not yet supported for class-wide types
--  EXPECT: opt_reject.adb:71:22: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_reject.adb:78:19: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_reject.adb:86:19: error: null inclusion is not yet supported for components of protected types
--  NOT-EXPECT: opt_reject.adb:45:
--  ERRORS: 19
--  (X12, X13 and A1, types of other units, are accepted since step 3.4;
--  X11, of an untagged private type, since null inclusions of private
--  types are supported; X05, X08 and the tagged self references at lines
--  55 and 62, of specific tagged types, since they are supported too)
