--  Type_Invariant of T on the parameters and results of type "null or T" of
--  the public subprograms: the value is checked as for a parameter or result
--  of type T, and nothing is evaluated for null. Checks counts the
--  evaluations of the invariants.

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: result valid: passed, checks 1
--  OUTPUT: result invalid: failed, checks 1
--  OUTPUT: result null: passed, checks 0
--  OUTPUT: in out valid: passed, checks 1
--  OUTPUT: in out invalid: failed, checks 1
--  OUTPUT: in out set to null: passed, checks 0
--  OUTPUT: out invalid: failed, checks 1
--  OUTPUT: in valid: passed, checks 1
--  OUTPUT: in invalid: failed, checks 1
--  OUTPUT: in null: passed, checks 0
--  OUTPUT: early return: failed, checks 1
--  OUTPUT: last return: passed, checks 1
--  OUTPUT: extended return: failed, checks 1
--  OUTPUT: tagged result: failed, checks 1
--  OUTPUT: tagged result null: passed, checks 0
--  OUTPUT: tagged in out: failed, checks 1
--  OUTPUT: private function: passed, checks 0

pragma Assertion_Policy (Check);

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Type_Invariant is

   package Dates is
      Checks : Natural := 0;
      Last   : Integer := 31;

      type Date is private with Type_Invariant => Is_Valid (Date);
      function Is_Valid (D : Date) return Boolean;

      type Box is tagged private with Type_Invariant => Is_Full (Box);
      function Is_Full (B : Box) return Boolean;

      function Make (Day : Integer) return null or Date;
      procedure Change (D : in out null or Date; Day : Integer);
      procedure Clear (D : in out null or Date);
      procedure Create (D : out null or Date; Day : Integer);
      procedure Look (D : null or Date);
      function Pick (Day : Integer; Early : Boolean) return null or Date;
      function Build (Day : Integer) return null or Date;

      function Make_Box (N : Integer) return null or Box;
      function No_Box return null or Box;
      procedure Change_Box (B : in out null or Box; N : Integer);

      procedure Use_Private;
   private
      type Date is record
         Day : Integer := 1;
      end record;

      type Box is tagged record
         N : Integer := 1;
      end record;
   end Dates;

   package body Dates is

      function Is_Valid (D : Date) return Boolean is
      begin
         Checks := Checks + 1;
         return D.Day in 1 .. Last;
      end Is_Valid;

      function Is_Full (B : Box) return Boolean is
      begin
         Checks := Checks + 1;
         return B.N > 0;
      end Is_Full;

      function Make (Day : Integer) return null or Date is
      begin
         if Day = 0 then
            return null;
         end if;

         return Date'(Day => Day);
      end Make;

      procedure Change (D : in out null or Date; Day : Integer) is
      begin
         D := Date'(Day => Day);
      end Change;

      procedure Clear (D : in out null or Date) is
      begin
         D := null;
      end Clear;

      procedure Create (D : out null or Date; Day : Integer) is
      begin
         D := Date'(Day => Day);
      end Create;

      procedure Look (D : null or Date) is
      begin
         null;
      end Look;

      function Pick (Day : Integer; Early : Boolean) return null or Date is
      begin
         if Early then
            return Date'(Day => Day);
         end if;

         return Date'(Day => 1);
      end Pick;

      subtype Maybe_Date is null or Date;

      function Build (Day : Integer) return null or Date is
      begin
         --  "null or" is not accepted in an extended return statement

         return R : Maybe_Date do
            R := Date'(Day => Day);
         end return;
      end Build;

      function Make_Box (N : Integer) return null or Box is
      begin
         return Box'(N => N);
      end Make_Box;

      function No_Box return null or Box is
      begin
         return null;
      end No_Box;

      procedure Change_Box (B : in out null or Box; N : Integer) is
      begin
         B := Box'(N => N);
      end Change_Box;

      function Hidden return null or Date is
      begin
         return Date'(Day => 40);
      end Hidden;

      procedure Use_Private is
         D : constant null or Date := Hidden;
      begin
         pragma Assert (D /= null);
      end Use_Private;

   end Dates;

   use Dates;

   procedure Report (Name : String; Passed : Boolean) is
   begin
      Put_Line
        (Name & (if Passed then ": passed" else ": failed")
         & ", checks" & Checks'Image);
   end Report;

begin
   begin
      Checks := 0;
      declare
         D : constant null or Date := Make (2);
      begin
         Report ("result valid", True);
      end;
   exception
      when Assertion_Error => Report ("result valid", False);
   end;

   begin
      Checks := 0;
      declare
         D : constant null or Date := Make (40);
      begin
         Report ("result invalid", True);
      end;
   exception
      when Assertion_Error => Report ("result invalid", False);
   end;

   begin
      Checks := 0;
      declare
         D : constant null or Date := Make (0);
      begin
         Report ("result null", True);
      end;
   exception
      when Assertion_Error => Report ("result null", False);
   end;

   declare
      D : null or Date := Make (2);
   begin
      begin
         Checks := 0;
         Change (D, 3);
         Report ("in out valid", True);
      exception
         when Assertion_Error => Report ("in out valid", False);
      end;

      begin
         Checks := 0;
         Change (D, 40);
         Report ("in out invalid", True);
      exception
         when Assertion_Error => Report ("in out invalid", False);
      end;

      begin
         Checks := 0;
         Clear (D);
         Report ("in out set to null", True);
      exception
         when Assertion_Error => Report ("in out set to null", False);
      end;

      begin
         Checks := 0;
         Create (D, 40);
         Report ("out invalid", True);
      exception
         when Assertion_Error => Report ("out invalid", False);
      end;
   end;

   declare
      D : constant null or Date := Make (20);
      N : constant null or Date := null;
   begin
      begin
         Checks := 0;
         Look (D);
         Report ("in valid", True);
      exception
         when Assertion_Error => Report ("in valid", False);
      end;

      --  The client cannot build an invalid value: make this one invalid

      Last := 10;

      begin
         Checks := 0;
         Look (D);
         Report ("in invalid", True);
      exception
         when Assertion_Error => Report ("in invalid", False);
      end;

      Last := 31;

      begin
         Checks := 0;
         Look (N);
         Report ("in null", True);
      exception
         when Assertion_Error => Report ("in null", False);
      end;
   end;

   begin
      Checks := 0;
      declare
         D : constant null or Date := Pick (40, Early => True);
      begin
         Report ("early return", True);
      end;
   exception
      when Assertion_Error => Report ("early return", False);
   end;

   begin
      Checks := 0;
      declare
         D : constant null or Date := Pick (40, Early => False);
      begin
         Report ("last return", True);
      end;
   exception
      when Assertion_Error => Report ("last return", False);
   end;

   begin
      Checks := 0;
      declare
         D : constant null or Date := Build (40);
      begin
         Report ("extended return", True);
      end;
   exception
      when Assertion_Error => Report ("extended return", False);
   end;

   begin
      Checks := 0;
      declare
         B : constant null or Box := Make_Box (0);
      begin
         Report ("tagged result", True);
      end;
   exception
      when Assertion_Error => Report ("tagged result", False);
   end;

   begin
      Checks := 0;
      declare
         B : constant null or Box := No_Box;
      begin
         Report ("tagged result null", True);
      end;
   exception
      when Assertion_Error => Report ("tagged result null", False);
   end;

   declare
      B : null or Box := Make_Box (1);
   begin
      Checks := 0;
      Change_Box (B, 0);
      Report ("tagged in out", True);
   exception
      when Assertion_Error => Report ("tagged in out", False);
   end;

   Checks := 0;
   Use_Private;
   Report ("private function", True);
end Opt_Type_Invariant;
