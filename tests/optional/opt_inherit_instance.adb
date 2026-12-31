--  Operations inherited from a private type whose full view is an optional
--  scalar type, called in the bodies of instances: the values are checked
--  against the derived type as they are elsewhere, and null is kept

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Inherit_Instance is
   Bad : Natural := 0;
   Tot : Natural := 0;

   procedure Check (Id : Integer; OK : Boolean) is
   begin
      Tot := Tot + 1;

      if not OK then
         Bad := Bad + 1;
         Put_Line ("wrong:" & Id'Image);
      end if;
   end Check;

   package Pk is
      type P is private;

      procedure Big (X : out P);
      procedure Clear (X : in out P);
      function Make (I : Integer) return P;
      function Value (X : P) return Integer;
      procedure Run;

   private
      type P is null or range 0 .. 100;
   end Pk;

   package body Pk is
      procedure Big (X : out P) is
      begin
         X := 99;
      end Big;

      procedure Clear (X : in out P) is
      begin
         X := null;
      end Clear;

      function Make (I : Integer) return P is
        (if I < 0 then null else P (I));

      function Value (X : P) return Integer is
        (if X = null then -1 else Integer (X));

      type D is new P range 5 .. 60;
      type D0 is new P;
      subtype S is D0 range 5 .. 60;
      type E is new P with Dynamic_Predicate => E in 5 .. 60;
      subtype Q is D0 with Dynamic_Predicate => Q in 5 .. 60;

      generic
         type F is private;
         with procedure Big (X : out F) is <>;
         with procedure Clear (X : in out F) is <>;
         with function Make (I : Integer) return F is <>;
         with function Value (X : F) return Integer is <>;
      package G is
         procedure Go;
      end G;

      package body G is
         procedure Go is
            X : F := Make (7);
         begin
            Check (1, Value (X) = 7);

            begin
               Big (X);
               Check (2, False);
            exception
               when Assertion_Error | Constraint_Error =>
                  Check (3, Value (X) = 7);
            end;

            begin
               X := Make (80);
               Check (4, False);
            exception
               when Assertion_Error | Constraint_Error =>
                  Check (5, Value (X) = 7);
            end;

            Clear (X);
            Check (6, Value (X) = -1);
            X := Make (8);
            Check (7, Value (X) = 8);
            X := Make (-1);
            Check (8, Value (X) = -1);
         end Go;
      end G;

      --  The types are used by the body of an instance, which is analyzed
      --  after the end of the body of Pk.

      generic
      package H is
         procedure Go;
      end H;

      package body H is
         type N is new D;

         procedure Go is
            X : N := Make (7);
         begin
            Check (1, Value (X) = 7);

            begin
               Big (X);
               Check (2, False);
            exception
               when Assertion_Error | Constraint_Error =>
                  Check (3, Value (X) = 7);
            end;

            begin
               X := Make (80);
               Check (4, False);
            exception
               when Assertion_Error | Constraint_Error =>
                  Check (5, Value (X) = 7);
            end;

            Clear (X);
            Check (6, Value (X) = -1);
            X := Make (8);
            Check (7, Value (X) = 8);
            X := Make (-1);
            Check (8, Value (X) = -1);
         end Go;
      end H;

      package Of_D is new G (D);
      package Of_S is new G (S);
      package Of_E is new G (E);
      package Of_Q is new G (Q);
      package Of_N is new H;

      procedure Run is
         X : Q := Make (7);
      begin
         Of_D.Go;
         Of_S.Go;
         Of_E.Go;
         Of_Q.Go;
         Of_N.Go;

         begin
            Big (X);
            Check (9, False);
         exception
            when Assertion_Error => Check (10, Value (X) = 7);
         end;
      end Run;
   end Pk;
begin
   Pk.Run;

   Put_Line ((if Bad = 0 then "PASSED" else "FAILED") & Tot'Image);
end Opt_Inherit_Instance;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: PASSED 31

--  TEST: run -gnatX0 -gnata -O2 -gnatn -gnatVa
--  OUTPUT: PASSED 31
