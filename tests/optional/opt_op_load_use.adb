--  The same as opt_op_load.adb with operators made visible by a use clause,
--  for a type of the program and in an instance

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_op_load_p.ads
--  VALGRIND
--  OUTPUT: 50 2

with Opt_Op_Load_P;
with Ada.Text_IO;
procedure Opt_Op_Load_Use is
   use Opt_Op_Load_P;

   generic
      type T is private;
   package G is
      type R (N : Natural) is record
         A : String (1 .. N);
         B : T;
      end record;
      X : null or R;
      I : Integer := 1;
      J : Integer := Opt_Op_Load_P."+" (I, I);
   end G;

   package Inst is new G (Integer);

   package P is
      function "-" (L, R : null or Integer) return null or Integer is (2);
      Y : null or Inst.R := (3, "abc", 4);
      I : Integer := 5;
      J : Integer := I - I;
   end P;
begin
   P.Y := Inst.X;
   Inst.X := (1, "a", 2);
   P.Y := Inst.X;
   Ada.Text_IO.Put_Line
     (String'(Inst.J'Image (2 .. 3)) & String'(P.J'Image));
end Opt_Op_Load_Use;
