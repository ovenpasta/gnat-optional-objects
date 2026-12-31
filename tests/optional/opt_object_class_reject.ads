--  Null inclusion of a class-wide type: rejected, hence it stays in the tree

package Opt_Object_Class_Reject is
   type T is tagged record
      A : Integer;
   end record;

   X : null or T'Class;
end Opt_Object_Class_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_object_class_reject.ads:8:17: error: null inclusion is not yet supported for class-wide types
--  ERRORS: 1

--  Positive control for opt_invariant.adb: the -gnatdt tree dump shows the
--  flag when it is set
--  TEST: error -gnatX0 -gnatdt
--  EXPECT: Null_Inclusion_Present = True
--  EXPECT: error: null inclusion is not yet supported for class-wide types
