--  Null inclusions of untagged private types: a type of another unit whose
--  full view has a controlled component and which has a user-defined "="
--  (the optional of the package itself is declared before the full view;
--  the equality of the optionals is the visible "="), Unbounded_String,
--  and private types whose full view is elementary where only the partial
--  view is seen (Ada.Calendar.Time, System.Address: the value is held in a
--  block). Whole-value conversions both ways, "= null", assignment, moves,
--  aggregates of enclosing records, deep copies.

with Ada.Text_IO;           use Ada.Text_IO;
with Ada.Calendar;          use Ada.Calendar;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with System;
with Opt_Priv_Pkg;          use Opt_Priv_Pkg;

procedure Opt_Priv_Types is
   A, B : null or T;
   H    : Opt_T_Holder;

   type Pair is record
      U : null or Unbounded_String;
      W : null or Time;
   end record;

   P, Q : Pair;
   Ad   : null or System.Address;
   N    : Integer := 0;
begin
   A := Make (1);
   Put_Line ("live" & Live'Image);
   B := A;
   Put_Line ("eq " & Boolean'Image (A = B) & " live" & Live'Image);
   H.X := B'Move;
   Put_Line ("moved " & Boolean'Image (B = null) & Val (T'(H.X))'Image
             & " live" & Live'Image);
   A := null;
   H := (X => Make (5));
   B := Make (15);
   Put_Line ("live" & Live'Image & " " & Boolean'Image (H.X = B)
             & Boolean'Image (H.X = Make (6)));
   H.X := null;
   B := null;
   Put_Line ("live" & Live'Image);

   P := (U => To_Unbounded_String ("abc"), W => Time_Of (2026, 12, 8));
   Q := P;
   Append (P.U, "d");
   P.U := P.U & "e";
   Put_Line (To_String (Q.U) & " " & To_String (P.U) & " "
             & Boolean'Image (Q.U = To_Unbounded_String ("abc"))
             & Boolean'Image (P.W = Q.W) & Year (Q.W)'Image);
   Q.U := null;
   Put_Line (Boolean'Image (Q = P) & Boolean'Image (Q.U = null));

   Ad := N'Address;
   Put_Line (Boolean'Image (System."=" (System.Address'(Ad), N'Address)));
end Opt_Priv_Types;

--  TEST: run -gnatX0
--  WITH: support/opt_priv_pkg.ads support/opt_priv_pkg.adb
--  VALGRIND
--  MEMCHECK: valgrind the C library keeps the time zone data of Ada.Calendar, released by valgrind only
--  OUTPUT: live 1
--  OUTPUT: eq TRUE live 2
--  OUTPUT: moved TRUE 1 live 2
--  OUTPUT: live 3 FALSEFALSE
--  OUTPUT: live 0
--  OUTPUT: abc abcde TRUETRUE 2026
--  OUTPUT: FALSETRUE
--  OUTPUT: TRUE
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_priv_pkg.ads support/opt_priv_pkg.adb
--  VALGRIND
--  MEMCHECK: valgrind the C library keeps the time zone data of Ada.Calendar, released by valgrind only
--  OUTPUT: live 1
--  OUTPUT: eq TRUE live 2
--  OUTPUT: moved TRUE 1 live 2
--  OUTPUT: live 3 FALSEFALSE
--  OUTPUT: live 0
--  OUTPUT: abc abcde TRUETRUE 2026
--  OUTPUT: FALSETRUE
--  OUTPUT: TRUE
--  TEST: run -gnatX0 -gnatp
--  WITH: support/opt_priv_pkg.ads support/opt_priv_pkg.adb
--  VALGRIND
--  MEMCHECK: valgrind the C library keeps the time zone data of Ada.Calendar, released by valgrind only
--  OUTPUT: live 1
--  OUTPUT: eq TRUE live 2
--  OUTPUT: moved TRUE 1 live 2
--  OUTPUT: live 3 FALSEFALSE
--  OUTPUT: live 0
--  OUTPUT: abc abcde TRUETRUE 2026
--  OUTPUT: FALSETRUE
--  OUTPUT: TRUE
--  TEST: run -gnatX0 -gnatp -O2
--  WITH: support/opt_priv_pkg.ads support/opt_priv_pkg.adb
--  VALGRIND
--  MEMCHECK: valgrind the C library keeps the time zone data of Ada.Calendar, released by valgrind only
--  OUTPUT: live 1
--  OUTPUT: eq TRUE live 2
--  OUTPUT: moved TRUE 1 live 2
--  OUTPUT: live 3 FALSEFALSE
--  OUTPUT: live 0
--  OUTPUT: abc abcde TRUETRUE 2026
--  OUTPUT: FALSETRUE
--  OUTPUT: TRUE
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/opt_priv_pkg.ads support/opt_priv_pkg.adb
--  EXPECT-LINE: rejected: 0
