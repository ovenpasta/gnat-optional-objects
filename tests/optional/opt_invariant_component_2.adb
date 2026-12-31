--  The invariant of a component null or D is also checked when the functions of
--  the invariants have parameters null or D, and its value cannot be released
--  meanwhile.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: ok 2 1
--  OUTPUT: plain 1 1 ADA.ASSERTIONS.ASSERTION_ERROR
--  OUTPUT: optional 2 1 ADA.ASSERTIONS.ASSERTION_ERROR
--  OUTPUT: outer 0 1 ADA.ASSERTIONS.ASSERTION_ERROR
--  OUTPUT: System.Optional_Pins.Raise_In_Use: optional object is in use

with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Invariant_Component_2 is

   package P is
      type D is private with Type_Invariant => Ok (D);
      function Ok (X : null or D) return Boolean;

      type E is private with Type_Invariant => Ok_E (E);
      function Ok_E (X : null or E) return Boolean;
      procedure Set (X : in out E; Plain, Opt, Outer : Integer);

      D_Checks, E_Checks : Integer := 0;
   private
      type D is record
         A : Integer := 1;
      end record;
      type E is record
         A : Integer := 1;
         C : D;
         B : null or D;
      end record with Dynamic_Predicate => E.A < 50;
   end P;

   package body P is
      function Ok (X : null or D) return Boolean is
      begin
         D_Checks := D_Checks + 1;
         return X.A > 0;
      end Ok;

      function Ok_E (X : null or E) return Boolean is
      begin
         E_Checks := E_Checks + 1;
         return X.A > 0;
      end Ok_E;

      procedure Set (X : in out E; Plain, Opt, Outer : Integer) is
      begin
         X := (A => Outer, C => (A => Plain), B => D'(A => Opt));
      end Set;
   end P;

   --  The invariant function releases the value that is checked

   package Q is
      type D is private with Type_Invariant => Ok (D);
      function Ok (X : D) return Boolean;
      type E is private;
      procedure Set (X : in out E);
      procedure Go;
   private
      type D is record
         A : Integer := 1;
      end record;
      type E is record
         B : null or D;
      end record;
   end Q;

   package body Q is
      G     : E;
      Armed : Boolean := False;

      function Ok (X : D) return Boolean is
      begin
         if Armed then
            Armed := False;
            G.B := null;
         end if;

         return X.A > 0;
      end Ok;

      procedure Set (X : in out E) is
      begin
         X.B := D'(A => 1);
      end Set;

      procedure Go is
      begin
         Set (G);
         Armed := True;
         Set (G);
      end Go;
   end Q;

   procedure Test (Name : String; Plain, Opt, Outer : Integer) is
      X : P.E;
   begin
      P.D_Checks := 0;
      P.E_Checks := 0;
      P.Set (X, Plain, Opt, Outer);
      Put_Line (Name & P.D_Checks'Image & P.E_Checks'Image);
   exception
      when Exc : others =>
         Put_Line
           (Name & P.D_Checks'Image & P.E_Checks'Image & " "
            & Exception_Name (Exc));
   end Test;

begin
   Test ("ok", 1, 1, 1);
   Test ("plain", -1, 1, 1);
   Test ("optional", 1, -1, 1);
   Test ("outer", 1, 1, -1);

   Q.Go;
   Put_Line ("not reached");
exception
   when Exc : Program_Error =>
      Put_Line (Exception_Message (Exc));
end Opt_Invariant_Component_2;
