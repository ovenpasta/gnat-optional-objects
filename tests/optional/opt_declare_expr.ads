--  Null inclusion in object declarations inside declare expressions, which
--  are analyzed (and copied) in defaults, aspects and predicates

package Opt_Declare_Expr is
   type T is record
      A : Integer;
   end record;

   function F (X : Integer :=
                 (declare D : constant null or T := (A => 1); begin D.A))
     return Integer
     with Pre  => (declare E : constant null or T := (A => X);
                   begin E.A > 0),
          Post => (declare P : constant null or T := (A => F'Result);
                   begin P.A > 0);

   type R is record
      C : Integer := (declare Q : constant null or T := (A => 1); begin Q.A);
   end record
     with Dynamic_Predicate =>
       (declare Z : constant null or T := (A => R.C); begin Z.A > 0);

   B : constant Boolean :=
     (declare Y : constant null or T := (A => 2); begin Y.A = 2);
end Opt_Declare_Expr;

--  Each position parses with -gnatX0; the tree printer shows NULL OR
--  TEST: compile -gnats -gnatX0 -gnatdo
--  EXPECT: d : constant null or t := (
--  EXPECT: e : constant null or t := (
--  EXPECT: p : constant null or t := (
--  EXPECT: q : constant null or t := (
--  EXPECT: z : constant null or t := (
--  EXPECT: y : constant null or t := (
--  NOT-EXPECT: error

--  Without -gnatX0 each position is rejected as an extension
--  TEST: error
--  EXPECT: opt_declare_expr.ads:10:40: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_declare_expr.ads:12:41: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_declare_expr.ads:14:41: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_declare_expr.ads:18:44: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_declare_expr.ads:21:30: error: null inclusion is a GNAT-specific extension
--  EXPECT: opt_declare_expr.ads:24:28: error: null inclusion is a GNAT-specific extension
--  ERRORS: 24

--  With -gnatX0, full analysis gives only "not yet supported"
--  TEST: error -gnatX0
--  EXPECT: opt_declare_expr.ads:10:48: error: null inclusion is not yet supported
--  EXPECT: opt_declare_expr.ads:12:49: error: null inclusion is not yet supported
--  EXPECT: opt_declare_expr.ads:14:49: error: null inclusion is not yet supported
--  EXPECT: opt_declare_expr.ads:18:52: error: null inclusion is not yet supported
--  EXPECT: opt_declare_expr.ads:21:38: error: null inclusion is not yet supported
--  EXPECT: opt_declare_expr.ads:24:36: error: null inclusion is not yet supported
--  ERRORS: 6
