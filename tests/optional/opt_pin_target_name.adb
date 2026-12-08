--  Interference check (pins), review4/s/t01.adb (W2): target name @ with a
--  controlled target through an optional object; GNAT wraps the assignment
--  in a procedure with an in out parameter, evaluated before the source,
--  which releases the optional object.

--  Target name @ with a controlled target through an optional: GNAT wraps
--  the assignment in a procedure with an in out parameter (by reference),
--  evaluated before the right-hand side.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions;
with Opt_Pin_Ctl;
procedure Opt_Pin_Target_Name is
   type Node is record
      P    : Opt_Pin_Ctl.C;
      S    : String (1 .. 64) := (others => 's');
      Left : null or Node;
   end record;
   X : null or Node;
   function Nuke return Boolean is begin X := null; return True; end Nuke;
   function Nuke_S return String is begin X := null; return (1 .. 64 => 'w'); end Nuke_S;
   function Mk return Node is (P => <>, S => (others => 'a'), Left => Node'(P => <>, S => (others => 'b'), Left => null));
   Y : Opt_Pin_Ctl.C;
begin
   for T in 1 .. 3 loop
      X := Mk;
      begin
         case T is
            when 1 => X.Left.P := (if Nuke then Y else @);
            when 2 => X.Left.S := (if Nuke then Nuke_S else @);
            when others => X.Left.S (1 .. 64) := (if Nuke then (1 .. 64 => 'v') else @);
         end case;
         Put_Line (T'Image & " done");
      exception
         when E : others => Put_Line (T'Image & " " & Ada.Exceptions.Exception_Information (E));
      end;
   end loop;
   X := null;
   Put_Line ("live" & Opt_Pin_Ctl.Live'Image & " errors" & Opt_Pin_Ctl.Fin_Count'Image);
end Opt_Pin_Target_Name;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_ctl.ads
--  WITH: support/opt_pin_ctl.adb
--  VALGRIND
--  OUTPUT:  1 raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  2 raised CONSTRAINT_ERROR : opt_pin_target_name.adb:29 access check failed
--  OUTPUT:
--  OUTPUT:  3 raised CONSTRAINT_ERROR : opt_pin_target_name.adb:30 access check failed
--  OUTPUT:
--  OUTPUT: live 1 errors 6

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_ctl.ads
--  WITH: support/opt_pin_ctl.adb
--  VALGRIND
--  OUTPUT:  1 raised PROGRAM_ERROR : System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT:
--  OUTPUT:  2 raised CONSTRAINT_ERROR : opt_pin_target_name.adb:29 access check failed
--  OUTPUT:
--  OUTPUT:  3 raised CONSTRAINT_ERROR : opt_pin_target_name.adb:30 access check failed
--  OUTPUT:
--  OUTPUT: live 1 errors 6
