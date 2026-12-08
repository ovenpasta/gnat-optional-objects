--  Null inclusions of private, tagged and abstract types that stay
--  rejected, next to legal ones: a private type whose full view, visible
--  where the null inclusion is checked, is elementary; a limited private
--  type; an abstract tagged type; an interface type.

package Opt_Priv_Reject is
   type Num is private;
   type Lim is limited private;
   type Rec is private;
   type Abs_T is abstract tagged null record;
   type Ifc is interface;
   type Tag is tagged null record;

   X1 : null or Num;
   X2 : null or Lim;
   X3 : null or Rec;
   X4 : null or Abs_T;
   X5 : null or Ifc;
   X6 : null or Tag;
private
   type Num is new Integer;
   type Lim is limited record
      I : Integer;
   end record;
   type Rec is record
      I : Integer;
   end record;
end Opt_Priv_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_priv_reject.ads:14:17: error: null inclusion is not yet supported for elementary types
--  EXPECT: opt_priv_reject.ads:15:17: error: null inclusion is not yet supported for limited types
--  EXPECT: opt_priv_reject.ads:17:17: error: null inclusion is not allowed for abstract types
--  EXPECT: opt_priv_reject.ads:18:17: error: null inclusion is not yet supported for interface types
--  NOT-EXPECT: opt_priv_reject.ads:16:
--  NOT-EXPECT: opt_priv_reject.ads:19:
--  ERRORS: 4
