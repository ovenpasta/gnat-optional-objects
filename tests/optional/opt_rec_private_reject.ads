--  Recursive private types that are rejected, with the same messages as
--  without a private view: a component of the type itself, a null inclusion
--  of the class-wide type, of a constrained or abstract or limited type, of
--  the limited partial view, and a null inclusion of the partial view of a
--  type whose full view is elementary.

package Opt_Rec_Private_Reject is
   type T1 is private;
   type T2 is tagged private;
   type T3 (D : Integer) is private;
   type T4 is abstract tagged private;
   type T5 is limited private;
   type T6 is limited private;
   type T7 is private;
   type R7 is record
      V : null or T7;
   end record;
   type T8 is private;

private
   type T1 is record
      K : Integer := 1;
      L : T1;
   end record;

   type T2 is tagged record
      L : null or T2'Class;
   end record;

   type T3 (D : Integer) is record
      L : null or T3 (D);
   end record;

   type T4 is abstract tagged record
      L : null or T4;
   end record;

   type Lim is limited null record;

   type T5 is limited record
      L : null or T5;
   end record;

   type R6 is record
      L : null or T6;
   end record;

   type T6 is record
      V : null or R6;
   end record;

   type T7 is new Integer;

   --  Not rejected

   type T8 is record
      L : null or T8;
   end record;
end Opt_Rec_Private_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_rec_private_reject.ads:16:19: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_rec_private_reject.ads:23:11: error: reference to current instance of type does not denote a type (RM 8.6)
--  EXPECT: opt_rec_private_reject.ads:27:21: error: null inclusion is not yet supported for class-wide types
--  EXPECT: opt_rec_private_reject.ads:31:19: error: null inclusion of a constrained subtype is not yet supported
--  EXPECT: opt_rec_private_reject.ads:35:19: error: null inclusion is not allowed for abstract types
--  EXPECT: opt_rec_private_reject.ads:41:19: error: null inclusion is not yet supported for limited types
--  EXPECT: opt_rec_private_reject.ads:45:19: error: null inclusion is not yet supported for limited types
--  ERRORS: 7
