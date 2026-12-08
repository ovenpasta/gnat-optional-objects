--  Interference check (pins), review5/s/r/r4.adb: a part of the value of an
--  optional component of a container element passed by reference, the same
--  element passed for an in out formal and released by the callee:
--  Program_Error.

with Ada.Containers.Vectors;
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Container_Part is
   type Pay is record V : Integer := 0; B : String (1 .. 4) := "abcd"; end record;
   type Elem is record
      Id : Integer := 0;
      O  : null or Pay;
   end record;
   package Vecs is new Ada.Containers.Vectors (Positive, Elem);
   V : Vecs.Vector;
   procedure Upd (S : String; E : in out Elem) is
   begin
      E.O := null;
      Put_Line (S);
   end Upd;
begin
   V.Append (Elem'(Id => 1, O => Pay'(V => 5, B => "wxyz")));
   V (1).O := Pay'(V => 5, B => "wxyz");
   begin
      Upd (V (1).O.B, V (1));
   exception
      when Program_Error => Put_Line ("Program_Error");
   end;                      --  expect rejection
end Opt_Pin_Container_Part;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: Program_Error

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: Program_Error
