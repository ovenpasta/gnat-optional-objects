--  Overloaded values and bounds of a membership test with scalar optionals:
--  the interpretation is chosen by the test, whatever the order of the
--  declarations, and null checks of a choice are done only if it is reached

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Member_Overload is
   type My is new Integer;

   X    : null or Integer := 3;
   No_X : null or Integer;
   B    : null or Boolean := True;
   K    : Integer := 3;
   Bad  : Natural := 0;

   procedure Check (Id : Integer; Result, Expected : Boolean) is
   begin
      if Result /= Expected then
         Bad := Bad + 1;
         Put_Line ("wrong:" & Id'Image);
      end if;
   end Check;

   package Int_First is
      function F return null or Integer is (3);
      function F return null or Boolean is (True);
      function H (A : Integer) return Integer is (A);
      function H (A : Integer) return Boolean is (True);
   end Int_First;

   package Bool_First is
      function F return null or Boolean is (True);
      function F return null or Integer is (3);
      function H (A : Integer) return Boolean is (True);
      function H (A : Integer) return Integer is (A);
   end Bool_First;

   function "+" (L, R : Integer) return My is (0);

begin
   declare
      use Int_First;
   begin
      Check (1, X in F, True);
      Check (2, K in F | 5, True);
      Check (3, B in F, True);
      Check (4, K in 5 | H (X), True);
      Check (5, K in 9 | 1 .. H (X), True);
      Check (6, K in 3 | H (No_X), True);
      Check (7, X not in 4 | F, False);
   end;

   declare
      use Bool_First;
   begin
      Check (11, X in F, True);
      Check (12, K in F | 5, True);
      Check (13, B in F, True);
      Check (14, K in 5 | H (X), True);
      Check (15, K in 9 | 1 .. H (X), True);
      Check (16, K in 3 | H (No_X), True);
      Check (17, X not in 4 | F, False);

      begin
         Check (18, K in 4 | H (No_X), True);
         Check (19, True, False);
      exception
         when Constraint_Error => null;
      end;
   end;

   Check (21, K in 9 | X + 0, True);
   Check (22, K in 9 | X + 1, False);
   Check (23, X in 1 .. X + 0, True);

   Put_Line (Bad'Image);
end Opt_Member_Overload;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  0

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT:  0

--  TEST: run -gnatX0 -gnata -gnatVa -gnato33
--  OUTPUT:  0
