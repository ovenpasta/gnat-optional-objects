--  Review 4, item 6: the assignment of a conditional expression to an
--  optional object is distributed over its dependent expressions, and
--  X := (if C then X else null) gave the warning "useless assignment of X
--  to itself" (an error with -gnatwe, review4/s/e03.adb). A real assignment
--  of an object to itself still gets it.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Nat_Cond_Warn (C : Boolean; K : Integer) is
   type Node is record
      D    : Integer := 0;
      Left : null or Node;
   end record;
   type Holder is record
      O : null or Node;
   end record;
   X, Y : null or Node;
   H    : Holder;
begin
   X := (if C then X else null);
   X := (case K is when 1 => X, when 2 => Y, when others => null);
   X := (if C then (if K = 1 then null else X) else Y);
   H := (if C then H else (O => null));
   X.Left := (if C then X.Left else null);
   Y := Y;
   Put_Line (Boolean'Image (X = null) & Boolean'Image (H.O = null));
end Opt_Nat_Cond_Warn;

--  TEST: compile -gnatX0 -gnatwa
--  EXPECT: opt_nat_cond_warn.adb:25:06: warning: useless assignment of "Y" to itself
--  NOT-EXPECT: opt_nat_cond_warn.adb:20:
--  NOT-EXPECT: opt_nat_cond_warn.adb:21:
--  NOT-EXPECT: opt_nat_cond_warn.adb:22:
--  NOT-EXPECT: opt_nat_cond_warn.adb:23:
--  NOT-EXPECT: opt_nat_cond_warn.adb:24:
