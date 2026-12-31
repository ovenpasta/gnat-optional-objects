--  The null check of an operand is not lost if the value of the operator does
--  not depend on it (X * 0), when the enclosing expression can be folded or
--  the enclosing loop has no other effect

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Predef_Ops_Fold is
   type Mod_8 is mod 8;
   Yes : constant Boolean := True;

   Raised, Kept : Natural := 0;

   procedure Run
     (X  : null or Integer;
      M  : null or Mod_8;
      F  : null or Float;
      K  : Integer);
   --  Evaluate the expressions and count the exceptions

   procedure Run
     (X  : null or Integer;
      M  : null or Mod_8;
      F  : null or Float;
      K  : Integer)
   is
      function Get return null or Integer is (X);

      R : Integer := 0;
      B : Boolean := True;
      E : Float   := 1.0;
      N : Mod_8   := 0;
   begin
      for J in 1 .. 34 loop
         begin
            case J is
               when 1  => R := X * 0;
               when 2  => R := (if True then X * 0 else 1);
               when 3  => R := (if False then 1 else X * 0);
               when 4  => R := (if Yes then 0 * X else 1);
               when 5  => R := (if True then X mod 1 else 1);
               when 6  => R := (if True then X rem 1 else 1);
               when 7  => R := (if True then X ** 0 else 0) - 1;
               when 8  => R := (if False then 1 elsif True then X * 0 else 1);
               when 9  => R := (case Yes is when True => X * 0,
                                            when False => 1);
               when 10 => R := (if True then (if True then X * 0 else 2)
                                else 1);
               when 11 => R := (if True then X * 0 * 3 else 1);
               when 12 => R := (if True then (X + K) * 0 else 1);
               when 13 => R := (if True then Integer (X) * 0 else 1);
               when 14 => R := (if True then Get * 0 else 1);
               when 15 => R := (if True then (if K = 1 then X else Get) * 0
                                else 1);
               when 16 => R := (if True then
                                  (declare
                                      Z : constant Integer := X * 0;
                                   begin Z)
                                else 1);
               when 17 => R := (if K > 0 then X * 0 else 1);
               when 18 => N := (if True then M * 0 else 1);
               when 19 => N := (if True then M mod 1 else 1);
               when 20 => N := (if True then M ** 0 else 0) - 1;
               when 21 => E := (if True then F ** 0 else 0.0);
               when 22 => B := True and then X * 0 = 0;
               when 23 => B := X * 0 = 0 and then True;
               when 24 => B := X * 0 = 0 or else K > 1;
               when 25 => B := X mod 1 = 0 or True;
               when 26 => B := (if True then X >= Integer'First else False);
               when 27 => B := (for all Q in 1 .. K => X * 0 = 0);
               when 28 => B := (for all Q in 1 .. K => X >= Integer'First);
               when 29 => B := (for some Q in 1 .. K => X ** 0 = 1);

               when 30 =>
                  if X * 0 /= 0 then
                     B := False;
                  end if;

               when 31 =>
                  while X * 0 /= 0 loop
                     B := False;
                  end loop;

               when 32 =>
                  for Q in 1 .. K loop
                     if X * 0 = 1 then
                        B := False;
                     end if;
                  end loop;

               when 33 =>
                  for Q in 1 .. K loop
                     if Integer (X) < Integer'First then
                        B := False;
                     end if;
                  end loop;

               when 34 =>
                  case X * 0 is
                     when 0      => null;
                     when others => B := False;
                  end case;
            end case;

            if R /= 0 or else N /= 0 or else E /= 1.0 or else not B then
               Put_Line ("wrong value:" & J'Image);
            end if;

            Kept := Kept + 1;

            if X = null then
               Put_Line ("not raised:" & J'Image);
            end if;
         exception
            when Constraint_Error => Raised := Raised + 1;
         end;
      end loop;
   end Run;

begin
   Run (5, 3, 2.0, 1);
   Put_Line (Kept'Image & Raised'Image);
   Run (null, null, null, 1);
   Put_Line (Kept'Image & Raised'Image);
end Opt_Predef_Ops_Fold;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  34 0
--  OUTPUT:  34 34
--  TEST: run -gnatX0 -gnato2
--  OUTPUT:  34 0
--  OUTPUT:  34 34
--  TEST: run -gnatX0 -O2 -gnatn
--  OUTPUT:  34 0
--  OUTPUT:  34 34
