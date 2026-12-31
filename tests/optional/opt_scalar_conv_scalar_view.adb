--  Conversions of optional scalars to a type that excludes null, as actuals of
--  mode in out: the actual must have a value, and is checked when it is copied
--  back (not with -gnatVa: GNAT then loses the value of any view conversion
--  that changes the size or the representation, also without optional types)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Conv_Scalar_View is
   subtype Dig is Long_Integer range 0 .. 9;
   subtype Opt_Dig is null or Dig;
   X : Opt_Dig := 8;
   procedure Io (Z : in out Float) is begin Z := Z + 1.0; end Io;
begin
   Io (Float (X));
   Put_Line (Boolean'Image (X = 9));

   begin
      Io (Float (X));
      Put_Line ("BAD range");
   exception
      when Constraint_Error => Put_Line (Boolean'Image (X = 9));
   end;

   begin
      X := null;
      Io (Float (X));
      Put_Line ("BAD null");
   exception
      when Constraint_Error => Put_Line (Boolean'Image (X = null));
   end;
end Opt_Scalar_Conv_Scalar_View;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE

--  TEST: run -gnatX0 -gnata -O2 -gnatN
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: TRUE
