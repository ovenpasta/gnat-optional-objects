--  Warnings for a static value that fails the static predicate of S, converted
--  to "null or S" in a default expression or in an expression function, before
--  S is frozen: as for S itself

procedure Opt_Static_Default is
   subtype S is Integer range 1 .. 10 with Static_Predicate => S in 1 | 3;
   subtype O is null or S;
   type R is record
      C : O := 2;
      D : O := 3;
      E : O := null;
   end record;
   function F return O is (2);
   function G return O is (3);
   type A is array (1 .. 2) of O;
   function H return A is (1, 5);
begin
   null;
end Opt_Static_Default;

--  TEST: compile -gnatX0
--  EXPECT: opt_static_default.adb:9:16: warning: static expression fails static predicate check on "S"
--  EXPECT: opt_static_default.adb:13:28: warning: static expression fails static predicate check on "S"
--  EXPECT: opt_static_default.adb:16:31: warning: static expression fails static predicate check on "S"

--  TEST: compile -gnatX0 -gnata
--  EXPECT: opt_static_default.adb:9:16: warning: static expression fails static predicate check on "S"
--  EXPECT: opt_static_default.adb:13:28: warning: static expression fails static predicate check on "S"
--  EXPECT: opt_static_default.adb:16:31: warning: static expression fails static predicate check on "S"
