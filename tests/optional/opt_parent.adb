--  Null inclusion in a subunit: analyzed with its parent

procedure Opt_Parent is
   type T is record
      A : Integer;
   end record;

   procedure Sub (P : null or T) is separate;
begin
   null;
end Opt_Parent;

--  Since step 2.4, the parameter P is supported too, in the stub and in the
--  subunit; since phase 2.1, the object L of the subunit is (T is declared
--  in the parent body, in the same unit)
--  TEST: compile -gnatX0
--  WITH: support/opt_parent-sub.adb
--  NOT-EXPECT: error

--  -gnatG prints the wrapper type for the parameters and for L
--  TEST: compile -gnatX0 -gnatG
--  WITH: support/opt_parent-sub.adb
--  EXPECT: procedure opt_parent__sub (p : opt_parent__tNI) is separate;
--  EXPECT: procedure opt_parent__sub (p : opt_parent__tNI) is
--  EXPECT: l : opt_parent__tNI;

--  TEST: error
--  WITH: support/opt_parent-sub.adb
--  EXPECT: opt_parent.adb:8:23: error: null inclusion is a GNAT-specific extension
--  ERRORS: 2
