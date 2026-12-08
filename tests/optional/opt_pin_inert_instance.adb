--  Interference check (pins), review7 A5: a call to a subprogram of an
--  instance of a generic unit of the library is treated as possibly
--  executing user code unless every actual type is inert: Enumeration_IO of
--  a type with a user-defined Put_Image (called by Put through 'Image), and
--  GNAT.Dynamic_Tables of a type whose default initialization calls user
--  code (when the table grows) both release the optional object while a
--  part of it is passed by reference: Program_Error, the object unchanged.
--  The instance for a type without such operations takes no pin.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Inert_P; use Opt_Inert_P;
procedure Opt_Pin_Inert_Instance is
   package CIO is new Ada.Text_IO.Enumeration_IO (Color);
   package PIO is new Ada.Text_IO.Enumeration_IO (Plain);
   T : Tab.Instance;
begin
   X := (others => <>);
   begin
      CIO.Put (To => X.S, Item => Green);
      Put_Line ("1 no exception");
   exception
      when Program_Error =>
         Put_Line ("1 PE ok, X kept: " & Boolean'Image (X /= null));
   end;

   X := (others => <>);
   PIO.Put (To => X.S, Item => Black);
   Put_Line ("2 " & X.S (1 .. 5));

   Tab.Init (T);
   Y := (others => <>);
   Armed := True;
   begin
      Tab.Append_All (T, Y.Vals);
      Put_Line ("3 no exception");
   exception
      when Program_Error =>
         Put_Line ("3 PE ok, Y kept: " & Boolean'Image (Y /= null));
   end;
   Tab.Free (T);
end Opt_Pin_Inert_Instance;

--  (VALGRIND-ACCESS: GNAT.Dynamic_Tables.Grow leaks the new table when
--  the initialization of its components propagates an exception.)

--  TEST: run -gnatX0
--  WITH: support/opt_inert_p.ads support/opt_inert_p.adb
--  VALGRIND-ACCESS
--  OUTPUT: 1 PE ok, X kept: TRUE
--  OUTPUT: 2 BLACK
--  OUTPUT: 3 PE ok, Y kept: TRUE

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_inert_p.ads support/opt_inert_p.adb
--  VALGRIND-ACCESS
--  OUTPUT: 1 PE ok, X kept: TRUE
--  OUTPUT: 2 BLACK
--  OUTPUT: 3 PE ok, Y kept: TRUE
