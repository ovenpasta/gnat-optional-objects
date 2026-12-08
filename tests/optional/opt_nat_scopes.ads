--  Step 2.4: wrappers first needed by the profiles of a protected function
--  and procedure, of an access-to-function component and of an access-to-
--  procedure parameter are declared in the package, before the protected
--  type, the record type and the subprogram, not inside them.

package Opt_Nat_Scopes is
   type T1 is record A : Integer; end record;
   type T2 is record A : Integer; end record;
   type T3 is record A : Integer; end record;
   type T4 is record A : Integer; end record;
   protected type PT is
      procedure Put (X : null or T1);
      function Get return null or T2;
   private
      V : Integer := 0;
   end PT;
   type R is record
      C : access function (X : null or T3) return Integer;
   end record;
   procedure P (F : access procedure (X : null or T4));
   X1 : null or T1;
   X2 : null or T2;
   X3 : null or T3;
   X4 : null or T4;
end Opt_Nat_Scopes;

--  TEST: compile -gnatX0 -gnatc -gnatG
--  EXPECT: type t1NI is record
--  EXPECT: type t2NI is record
--  EXPECT: type t3NI is record
--  EXPECT: type t4NI is record
--  EXPECT: procedure put (x : t1NI);
--  EXPECT: function get return t2NI;
--  EXPECT: c : access function (x : t3NI) return integer;
--  EXPECT: procedure p (f : access procedure (x : t4NI));
--  NOT-EXPECT: : error:
