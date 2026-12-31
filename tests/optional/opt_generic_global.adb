--  Null inclusions in a generic unit of a type for which there is one before
--  the unit: the type is the same in the instances. Also in nested generic
--  units, child units and templates that are instantiated in a template.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_generic_global_p.ads support/opt_generic_global_p-c.ads support/opt_generic_global_p-c.adb
--  VALGRIND
--  OUTPUT:  3 4 7
--  OUTPUT:  9 9 9 TRUE
--  OUTPUT:  5 5 8
--  OUTPUT:  1 2
--  OUTPUT: TRUE TRUE TRUE
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_generic_global_p.ads support/opt_generic_global_p-c.ads support/opt_generic_global_p-c.adb
--  VALGRIND
--  OUTPUT:  3 4 7
--  OUTPUT:  9 9 9 TRUE
--  OUTPUT:  5 5 8
--  OUTPUT:  1 2
--  OUTPUT: TRUE TRUE TRUE

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Generic_Global_P;
with Opt_Generic_Global_P.C;
procedure Opt_Generic_Global is
   package P renames Opt_Generic_Global_P;
   use P;

   type T is record
      A : Integer;
   end record;

   A : null or T := (A => 1);
   S : null or String := "abc";

   generic
      type E is private;
   procedure Swap (X, Y : in out E);

   procedure Swap (X, Y : in out E) is
      Tmp : null or E := X;
      Glb : null or T := A;
      Str : null or String := S;
   begin
      X := Y;
      Y := E'(Tmp);
      if Glb = null or else Str /= S then
         Put_Line ("wrong");
      end if;
   end Swap;

   package I is new P.G (P.R);
   package O is new P.Outer (P.R, (A => 9));
   package N is new O.Inner;
   package C is new P.C;
   procedure Swap_T is new Swap (T);

   B : null or P.R := I.Copy ((A => 4));
   U : T := (A => 2);
   V : T := (A => 1);
begin
   I.Y := P.R'(A => 7);
   Put_Line (I.X.A'Image & B.A'Image & I.Y.A'Image);
   P.First := B;
   Put_Line (O.Before.V.A'Image & O.Here.X.V.A'Image & N.Get.V.A'Image & " "
             & Boolean'Image (N.Y = null));
   Put (C.X.A'Image & C.Y.A'Image);
   C.Set ((A => 8));
   Put_Line (C.X.A'Image);
   Swap_T (U, V);
   Put_Line (U.A'Image & V.A'Image);

   --  The left operand of a short circuit form is relocated

   Put_Line (Boolean'Image (S = "abc" and then S = "abc") & " "
             & Boolean'Image (I.X = P.R'(A => 3) and then S /= "ab") & " "
             & Boolean'Image (S /= "abc" or else "abc" = S));
end Opt_Generic_Global;
