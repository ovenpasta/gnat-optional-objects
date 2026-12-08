--  Interference check (pins), found while building the verifier: a copy of
--  a record (not optional) that has an optional component and a controlled
--  component whose user-defined Adjust releases the optional component of
--  the source. The deep adjustment of the copy used to copy the block of
--  the source after it had been freed (invalid read); the blocks of the
--  source are now pinned during the adjustment: Program_Error, no invalid
--  access, nothing leaked.

with Ada.Finalization;
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Adjust_Parts is
   type Ctl is new Ada.Finalization.Controlled with record
      N : Integer := 0;
   end record;
   overriding procedure Adjust (C : in out Ctl);

   type Leaf is record
      S : String (1 .. 64) := (others => 'a');
   end record;

   type Rec is record
      P    : Ctl;
      Left : null or Leaf;
   end record;

   Src : Rec;

   overriding procedure Adjust (C : in out Ctl) is
   begin
      if C.N = 1 then
         Src.Left := null;   --  release the block of the source of the copy
      end if;
   end Adjust;

begin
   Src.P.N := 1;
   Src.Left := (S => (others => 'b'));
   declare
      R : Rec := Src;
   begin
      Put_Line ("copied " & Boolean'Image (R.Left = null));
   end;
exception
   when Program_Error =>
      Put_Line ("PE ok, source kept: " & Boolean'Image (Src.Left /= null));
end Opt_Pin_Adjust_Parts;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: PE ok, source kept: TRUE

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: PE ok, source kept: TRUE
