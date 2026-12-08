--  Step 3.4: the null inclusions of types declared in other units that are
--  still rejected, each with a precise message (one per line)

limited with Opt_Xu_Limited;
with Ada.Strings.Unbounded;
with Ada.Containers.Vectors;
with Opt_Xu_Kinds;
with Opt_Xu_Kinds.Child;

package Opt_Xu_Reject is
   A : null or Opt_Xu_Kinds.Priv;
   B : null or Opt_Xu_Kinds.Lim;
   C : null or Opt_Xu_Kinds.Tag;
   D : null or Ada.Strings.Unbounded.Unbounded_String;
   E : null or Opt_Xu_Kinds.Sub;
   F : null or Opt_Xu_Kinds.Vec3;
   G : null or String (1 .. 3);
   H : null or Integer;
   procedure P (X : null or Opt_Xu_Limited.R);
   package V is new Ada.Containers.Vectors (Positive, Integer);
   I : null or V.Vector;
   J : null or Opt_Xu_Kinds.Gho with Ghost;

   --  Accepted

   K : null or Wide_String;
   L : null or Wide_Wide_String;
   M : null or Opt_Xu_Kinds.Rec;
   N : null or Opt_Xu_Kinds.Vec;
end Opt_Xu_Reject;

--  TEST: error -gnatX0
--  WITH: support/opt_xu_kinds.ads support/opt_xu_kinds.adb support/opt_xu_kinds-child.ads support/opt_xu_limited.ads
--  NOT-EXPECT: opt_xu_reject.ads:11:
--  EXPECT: opt_xu_reject.ads:12:28: error: null inclusion is not yet supported for limited types
--  NOT-EXPECT: opt_xu_reject.ads:13:
--  NOT-EXPECT: opt_xu_reject.ads:14:
--  EXPECT: opt_xu_reject.ads:15:28: error: null inclusion is not yet supported for a subtype other than a first subtype
--  EXPECT: opt_xu_reject.ads:16:28: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_xu_reject.ads:17:16: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_xu_reject.ads:18:16: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_xu_reject.ads:19:43: error: null inclusion is not supported for a type of a limited view (limited with)
--  NOT-EXPECT: opt_xu_reject.ads:21:
--  EXPECT: opt_xu_reject.ads:22:28: error: null inclusion is not yet supported for a Ghost type declared in another unit
--  EXPECT: opt_xu_kinds-child.ads:7:16: error: null inclusion is not yet supported for an incomplete type declared in another unit
--  NOT-EXPECT: opt_xu_kinds-child.ads:8:
--  ERRORS: 8

--  A and D (private types) and Y of the child unit (the full view of a
--  private type) are accepted since null inclusions of private types are
--  supported; C and I (specific tagged types, a record and the tagged
--  private type Vector) since null inclusions of tagged types are.
