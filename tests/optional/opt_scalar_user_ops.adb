--  User-defined operators with formals of the value type or of the optional
--  type apply to scalar optionals; Boolean optionals are still conditions

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_User_Ops is
   N : Natural := 0;
   package P is
      type T is range -100 .. 100;
      function "+" (L : T; R : Integer) return T;
      function "<" (L, R : null or T) return Boolean;
      function "not" (X : null or Boolean) return Integer;
      function "and" (L : Boolean; R : Integer) return Boolean;
   end P;
   package body P is
      function "+" (L : T; R : Integer) return T is (L + T (R));
      function "<" (L, R : null or T) return Boolean is
        (L = null and then R /= null);
      function "not" (X : null or Boolean) return Integer is (9);
      function "and" (L : Boolean; R : Integer) return Boolean is (L);
   end P;
   use P;
   X : null or T := 5;
   Y : null or T;
   K : Integer := 2;
   B : null or Boolean := True;
   C : Boolean := True;
   function F (I : Integer := 0) return Boolean is (True);
   function F return null or Boolean is (null);
   procedure Pre (V : Integer) with Pre => B;
   procedure Pre (V : Integer) is
   begin
      Put_Line ("pre");
   end Pre;
   subtype S is Integer with Dynamic_Predicate => B;
   subtype S2 is S with Dynamic_Predicate => S2 > 0;
   generic
   procedure G;
   procedure G is
   begin
      Put_Line (T'Image (X + K) & Boolean'Image (Y < X));
   end G;
   procedure I is new G;
begin
   Put_Line (T'Image (X + K) & T'Image ("+" (X, K)));
   Put_Line (Boolean'Image (Y < X) & Integer'Image (not B));
   Put_Line (Boolean'Image (B and K));
   I;
   if B then
      Put_Line ("if");
   end if;
   while B loop
      B := False;
   end loop;
   loop
      exit when not C or else F;
   end loop;
   B := True;
   pragma Assert (B);
   Pre (1);
   declare
      V : S2 := 3;
   begin
      Put_Line (Boolean'Image (V in S2));
   end;
   B := null;
   if B then
      Put_Line ("BAD");
   end if;
exception
   when Constraint_Error => Put_Line ("CE");
end Opt_Scalar_User_Ops;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  7 7
--  OUTPUT: TRUE 9
--  OUTPUT: TRUE
--  OUTPUT:  7TRUE
--  OUTPUT: if
--  OUTPUT: pre
--  OUTPUT: TRUE
--  OUTPUT: CE
--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT:  7 7
--  OUTPUT: TRUE 9
--  OUTPUT: TRUE
--  OUTPUT:  7TRUE
--  OUTPUT: if
--  OUTPUT: pre
--  OUTPUT: TRUE
--  OUTPUT: CE
--  TEST: run -gnatX0 -O2 -gnatVa -gnata
--  VALGRIND
--  OUTPUT:  7 7
--  OUTPUT: TRUE 9
--  OUTPUT: TRUE
--  OUTPUT:  7TRUE
--  OUTPUT: if
--  OUTPUT: pre
--  OUTPUT: TRUE
--  OUTPUT: CE
