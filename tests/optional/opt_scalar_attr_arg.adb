--  Attributes that need a value take the value of an optional argument, and
--  raise Constraint_Error if it is null; the image of null is "NULL"

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Scalar_Attr_Arg is
   type Flt is digits 6;
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;

   No_K : constant null or Integer := null;
   K5   : constant null or Integer := 5;
   R    : null or Integer;
   E    : null or Boolean;
   Z    : null or Even;
   G    : null or Flt;
   N    : Integer := 0;
   Bad  : Natural := 0;

   procedure Eval (Id : Integer);
   --  Evaluate attribute Id

   procedure Eval (Id : Integer) is
   begin
      case Id is
         when 1      => N := Integer'Pos (R);
         when 2      => R := Integer'Succ (R);
         when 3      => R := Integer'Max (1, R);
         when 4      => R := Integer'Min (No_K, 2);
         when 5      => R := Integer'Pred (No_K);
         when 6      => N := Boolean'Pos (E);
         when 7      => E := Boolean'Val (R);
         when 8      => N := Even'Pos (Z);
         when 9      => G := Flt'Rounding (G);
         when 10     => N := Flt'Exponent (G);
         when 11     => N := Boolean'Enum_Rep (E);
         when others => null;
      end case;
   end Eval;

begin
   for Id in 1 .. 11 loop
      begin
         Eval (Id);
         Bad := Bad + 1;
         Put_Line (Id'Image & ": no exception");
      exception
         when Constraint_Error => null;
      end;
   end loop;

   --  Not evaluated

   if N /= 0 then
      R := Integer'Succ (No_K);
   end if;

   if Integer'Succ (K5) /= 6 or else Integer'Max (K5, 3) /= 5
     or else Boolean'Val (Integer'Min (K5, 1)) /= True
     or else Z'Image /= "NULL"
   then
      Bad := Bad + 1;
   end if;

   if Bad /= 0 then
      raise Program_Error;
   end if;
end Opt_Scalar_Attr_Arg;

--  TEST: run -gnatX0 -gnata
--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  TEST: run -gnatX0 -gnata -gnatVa -gnato33
