--  Review7 A7: constructs that crashed the compiler with the interference
--  check: a discriminant constraint of a component and the entry index of
--  an accept statement in a selective accept now compile and run; the
--  family of an entry of a protected type is rejected cleanly (see
--  opt_unsupported_prot_family.adb).

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Unsupported_Contexts is
   type Rec is record
      N : Integer := 3;
   end record;
   X : null or Rec := (N => 3);

   task TF is
      entry F (Integer range 0 .. 200);
   end TF;
   task body TF is
   begin
      select
         accept F (X.N) do
            Put_Line ("accepted");
         end F;
      or
         delay 5.0;
      end select;
   end TF;
begin
   declare
      type R4 (D : Integer) is record
         null;
      end record;
      type R5 is record
         C : R4 (D => X.N);
      end record;
      V : R5;
   begin
      Put_Line (V.C.D'Image);
   end;
   TF.F (3);
end Opt_Unsupported_Contexts;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT:  3
--  OUTPUT: accepted
