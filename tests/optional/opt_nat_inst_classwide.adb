--  Review 5, F3 (review5/s/i/i2.adb): a class-wide type cannot be the actual
--  of Ada.Sequential_IO in a program with optional objects (a descendant has
--  an optional component, whose pointer the instance would copy).

--  Sequential_IO instantiated with a class-wide type whose descendant has an
--  optional component: not rejected, the read copies the internal pointer
with Ada.Sequential_IO;
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Nat_Inst_Classwide is
   type Pay is record V : Integer := 0; end record;
   type Root is tagged record I : Integer := 0; end record;
   type Der is new Root with record O : null or Pay; end record;
   package SIO is new Ada.Sequential_IO (Root'Class);
   F : SIO.File_Type;
   D : Root'Class := Der'(I => 1, O => Pay'(V => 42));
   D2 : Root'Class := Der'(I => 2, O => null);
begin
   SIO.Create (F, SIO.Out_File, "Opt_Nat_Inst_Classwide.dat");
   SIO.Write (F, D);
   SIO.Reset (F, SIO.In_File);
   SIO.Read (F, D2);
   SIO.Delete (F);
   Put_Line (Der (D2).O.V'Image);
end Opt_Nat_Inst_Classwide;

--  TEST: error -gnatX0
--  EXPECT: cannot be the actual of an instance of "Sequential_IO" in a program with optional objects
--  ERRORS: 2
