--  Interference check (pins), review6/s/c01.adb (item 6d): an exception
--  propagated by the initialization of a declaration whose pins are held
--  (a part of X passed by reference to a function that raises) removes
--  them, wherever the declaration is: in the declarative part of a body or
--  block, in a statement list (extension), in a package spec or body
--  nested in a subprogram, in the statements of a loop or of an if
--  statement, in a declare expression, a subtype declaration. X is then
--  released without Program_Error (it used to stay pinned for ever, and
--  its finalization at the end of the program failed).

with Ada.Text_IO; use Ada.Text_IO; with Ada.Exceptions; use Ada.Exceptions;
with Opt_Pin_Decl_P; use Opt_Pin_Decl_P;
procedure Opt_Pin_Decl_Exceptions is
   procedure Reset is begin X := (F => 1, A => (others => 1)); end;
   procedure Try (Tag : String; Proc : not null access procedure) is
   begin
      Reset;
      begin
         Proc.all;
      exception
         when E : others => Put_Line (Tag & ": " & Exception_Name (E) & " " & Exception_Message (E));
      end;
      begin
         X := null;   --  must succeed: nothing references X any more
         Put_Line (Tag & ": release ok");
      exception
         when E : others => Put_Line (Tag & ": release " & Exception_Name (E) & " " & Exception_Message (E));
      end;
   end Try;
   procedure T1 is   --  declaration in a statement list (extension)
   begin
      Put_Line ("t1");
      V : constant Integer := Boom (X);
      Put_Line (V'Image);
   end T1;
   procedure T2 is   --  declaration in a local package spec
      package Loc is
         V : constant Integer := Boom (X);
      end Loc;
   begin
      Put_Line (Loc.V'Image);
   end T2;
   procedure T3 is   --  declaration in a local package body
      package Loc is
         procedure Q;
      end Loc;
      package body Loc is
         V : constant Integer := Boom2 (X.A);
         procedure Q is begin null; end;
      end Loc;
   begin
      null;
   end T3;
   procedure T4 is   --  declaration in a loop's statements
   begin
      for I in 1 .. 2 loop
         V : constant Integer := Boom2 (X.A);
         Put_Line (V'Image);
      end loop;
   end T4;
   procedure T5 is   --  declaration in a declare expression
      V : Integer;
   begin
      V := (declare W : constant Integer := Boom (X); begin W + 1);
      Put_Line (V'Image);
   end T5;
   procedure T6 is   --  if statement's statements
   begin
      if X /= null then
         V : constant Integer := Boom2 (X.A);
         Put_Line (V'Image);
      end if;
   end T6;
   procedure T7 is
      V : constant Integer := Boom2 (X.A);   -- normal decl in body
   begin
      Put_Line (V'Image);
   end T7;
   procedure T8 is
   begin
      declare
         V : constant Integer := Boom2 (X.A);   -- normal decl in block
      begin
         Put_Line (V'Image);
      end;
   end T8;
   procedure T9 is
   begin
      declare
         subtype S is Integer range Boom2 (X.A) .. 10;   -- subtype decl
         V : S := 1;
      begin
         Put_Line (V'Image);
      end;
   end T9;
begin
   Try ("t1", T1'Access);
   Try ("t2", T2'Access);
   Try ("t3", T3'Access);
   Try ("t4", T4'Access);
   Try ("t5", T5'Access);
   Try ("t6", T6'Access);
   Try ("t7", T7'Access);
   Try ("t8", T8'Access);
   Try ("t9", T9'Access);
end Opt_Pin_Decl_Exceptions;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_decl_p.ads support/opt_pin_decl_p.adb
--  VALGRIND
--  OUTPUT: t1
--  OUTPUT: t1: CONSTRAINT_ERROR boom
--  OUTPUT: t1: release ok
--  OUTPUT: t2: CONSTRAINT_ERROR boom
--  OUTPUT: t2: release ok
--  OUTPUT: t3: CONSTRAINT_ERROR boom2
--  OUTPUT: t3: release ok
--  OUTPUT: t4: CONSTRAINT_ERROR boom2
--  OUTPUT: t4: release ok
--  OUTPUT: t5: CONSTRAINT_ERROR boom
--  OUTPUT: t5: release ok
--  OUTPUT: t6: CONSTRAINT_ERROR boom2
--  OUTPUT: t6: release ok
--  OUTPUT: t7: CONSTRAINT_ERROR boom2
--  OUTPUT: t7: release ok
--  OUTPUT: t8: CONSTRAINT_ERROR boom2
--  OUTPUT: t8: release ok
--  OUTPUT: t9: CONSTRAINT_ERROR boom2
--  OUTPUT: t9: release ok

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_decl_p.ads support/opt_pin_decl_p.adb
--  VALGRIND
--  OUTPUT: t1
--  OUTPUT: t1: CONSTRAINT_ERROR boom
--  OUTPUT: t1: release ok
--  OUTPUT: t2: CONSTRAINT_ERROR boom
--  OUTPUT: t2: release ok
--  OUTPUT: t3: CONSTRAINT_ERROR boom2
--  OUTPUT: t3: release ok
--  OUTPUT: t4: CONSTRAINT_ERROR boom2
--  OUTPUT: t4: release ok
--  OUTPUT: t5: CONSTRAINT_ERROR boom
--  OUTPUT: t5: release ok
--  OUTPUT: t6: CONSTRAINT_ERROR boom2
--  OUTPUT: t6: release ok
--  OUTPUT: t7: CONSTRAINT_ERROR boom2
--  OUTPUT: t7: release ok
--  OUTPUT: t8: CONSTRAINT_ERROR boom2
--  OUTPUT: t8: release ok
--  OUTPUT: t9: CONSTRAINT_ERROR boom2
--  OUTPUT: t9: release ok
