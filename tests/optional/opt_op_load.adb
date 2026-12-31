--  The run-time units that a null inclusion loads on demand are analyzed
--  without the operators that are visible at the null inclusion, here those
--  of an enclosing package. The type is in Standard.

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: 3
--  OUTPUT: 50
--  OUTPUT: 7
--  OUTPUT: 6

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Op_Load is
   package P is
      function "+" (L, R : null or Integer) return null or Integer is (50);
      function "-" (L, R : Integer) return Integer is (7);
      function "*" (L, R : null or Integer) return null or Integer is (6);

      package Q is
         S : null or String := "abc";
      end Q;

      --  They are visible again after it

      A : Integer := 1;
      X : Integer := A + A;
      Y : Integer := A - A;
      Z : Integer := A * A;
   end P;

   procedure Put (I : Integer) is
      S : constant String := I'Image;
   begin
      Put_Line (S (2 .. S'Last));
   end Put;
begin
   Put (P.Q.S'Length);
   Put (P.X);
   Put (P.Y);
   Put (P.Z);
end Opt_Op_Load;
