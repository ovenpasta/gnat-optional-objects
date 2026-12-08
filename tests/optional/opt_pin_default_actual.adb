--  Interference check (pins), review5/s/d2.adb (F1): a default actual
--  replaces the optional array whose element is passed for an in out
--  formal; the index check was made before. Explicit actual: evaluated first
--  (reordering), Constraint_Error. Default actual: the element is passed by
--  copy, its renaming is pinned with the facts (bounds) it relies on until
--  the call, so the replacement raises Program_Error.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Default_Actual is
   type Arr is array (Positive range <>) of Integer;
   X : null or Arr;
   function Repl return Integer is
   begin
      X := null;
      X := Arr'(1 .. 2 => 7);
      return 1;
   end Repl;
   procedure F6 (C : in out Integer; D : Integer := Repl) is
   begin
      C := 16#5A5A#;
   end F6;
   procedure F4 (C : in out Integer; D : Integer) is
   begin
      C := 16#5A5A#;
   end F4;
begin
   X := Arr'(1 .. 1000 => 0);
   begin
      F4 (X (500), Repl);
      Put_Line ("explicit: no exception, length" & X'Length'Image);
   exception
      when Constraint_Error => Put_Line ("explicit: Constraint_Error");
      when Program_Error => Put_Line ("explicit: Program_Error");
   end;
   X := Arr'(1 .. 1000 => 0);
   begin
      F6 (X (500));
      Put_Line ("default: no exception, length" & X'Length'Image);
   exception
      when Constraint_Error => Put_Line ("default: Constraint_Error");
      when Program_Error => Put_Line ("default: Program_Error");
   end;
   X := null;
end Opt_Pin_Default_Actual;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: explicit: Constraint_Error
--  OUTPUT: default: Program_Error

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: explicit: Constraint_Error
--  OUTPUT: default: Program_Error
