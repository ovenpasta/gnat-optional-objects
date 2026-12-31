--  The same as opt_op_load.adb with operators whose profile has no null

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: 5 6

with Ada.Text_IO;
procedure Opt_Op_Load_Plain is
   function "-" (L, R : Integer) return Integer is (5);
   function "*" (L, R : Integer) return Integer is (6);

   package P is
      S : null or String := "abc";
   end P;

   I : Integer := P.S'Length;
   A : constant Integer := I - I;
   B : constant Integer := I * I;
begin
   if P.S'Length /= 3 then
      raise Program_Error;
   end if;
   Ada.Text_IO.Put_Line
     (Character'Val (48 + A) & " " & Character'Val (48 + B));
end Opt_Op_Load_Plain;
