--  The predicate of S is evaluated once when a value is converted to null or
--  S, and the range is still checked for an object of S that holds a value out
--  of range (stored without checks). The predicate is not lost for the default
--  expressions of components, whose conversion does not evaluate it.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Scalar_Sub_Once is
   Count : Natural := 0;
   function Ok (X : Integer) return Boolean;
   function Ok (X : Integer) return Boolean is
   begin
      Count := Count + 1;
      return X mod 2 = 0;
   end Ok;
   subtype E is Integer with Dynamic_Predicate => Ok (E);
   subtype S is Integer range 1 .. 5;
   subtype Oe is null or E;
   subtype Os is null or S;
   function Id (X : Integer) return Integer is (X);
   procedure P (X : Oe) is null;
   procedure From_Formal (X : Integer) is
      L : Oe := X;
   begin
      Put_Line ("BAD formal");
   end From_Formal;
   Bad : Integer := 3;
   procedure Default_Formal (X : Oe := Bad) is null;
   J : Integer := 4;
   F : S := 1;
   A : Integer with Import, Address => F'Address;
   We : Oe;
   Ws : Os;
begin
   for K in 1 .. 11 loop
      Count := 0;
      A := 1;
      begin
         case K is
            when 1 => We := Id (2);
            when 2 => We := J;
            when 3 => P (Id (2));
            when 4 => We := Id (3);
            when 5 => P (Id (3));
            when 6 => A := Id (9); Ws := F;
            when 7 => Ws := Id (9);
            when 8 =>
               declare
                  type R is record C : Oe := Bad; end record;
                  X : R;
               begin
                  Put_Line ("BAD default");
               end;
            when 9 =>
               declare
                  type R is record C : Oe := Bad; end record;
                  X : R := (C => <>);
               begin
                  Put_Line ("BAD box");
               end;
            when 10 => From_Formal (3);
            when others => Default_Formal;
         end case;
         Put_Line (K'Image & " no exception, evaluated" & Count'Image);
      exception
         when X : others =>
            Put_Line (K'Image & " " & Exception_Name (X)
                      & ", evaluated" & Count'Image);
      end;
   end loop;
end Opt_Scalar_Sub_Once;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  1 no exception, evaluated 1
--  OUTPUT:  2 no exception, evaluated 1
--  OUTPUT:  3 no exception, evaluated 1
--  OUTPUT:  4 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  5 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  6 CONSTRAINT_ERROR, evaluated 0
--  OUTPUT:  7 CONSTRAINT_ERROR, evaluated 0
--  OUTPUT:  8 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  9 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  10 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  11 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1

--  TEST: run -gnatX0 -gnata -O2
--  OUTPUT:  1 no exception, evaluated 1
--  OUTPUT:  2 no exception, evaluated 1
--  OUTPUT:  3 no exception, evaluated 1
--  OUTPUT:  4 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  5 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  6 CONSTRAINT_ERROR, evaluated 0
--  OUTPUT:  7 CONSTRAINT_ERROR, evaluated 0
--  OUTPUT:  8 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  9 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  10 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  11 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1

--  TEST: run -gnatX0 -gnata -gnatVa
--  OUTPUT:  1 no exception, evaluated 1
--  OUTPUT:  2 no exception, evaluated 1
--  OUTPUT:  3 no exception, evaluated 1
--  OUTPUT:  4 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  5 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  6 CONSTRAINT_ERROR, evaluated 0
--  OUTPUT:  7 CONSTRAINT_ERROR, evaluated 0
--  OUTPUT:  8 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  9 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  10 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
--  OUTPUT:  11 ADA.ASSERTIONS.ASSERTION_ERROR, evaluated 1
