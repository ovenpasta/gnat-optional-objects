--  Review 8 k20 (tools/review8/a/s1/k20_subvariant.adb): the capture of
--  the value of the Subprogram_Variant expression is a declaration made for
--  the contract of the body, in a list that is attached to the body only
--  later; its pin got no cleanup, so when Nuke_Len (G.S) raised the
--  Program_Error of the interference check, the pin remained and the
--  finalization of G reported "finalize/adjust raised exception" instead.
--  Expected: the Program_Error of the check, and G finalized normally.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Pin_Contract_Decl is
   type Rec is record
      S : String (1 .. 20);
      N : Integer;
   end record;
   G : null or Rec := Rec'(S => (others => 'a'), N => 5);
   function Nuke_Len (S : String) return Integer is
   begin
      G := null;
      G := Rec'(S => (others => 'z'), N => 7);
      return Character'Pos (S (S'First)) + S'Length;
   end Nuke_Len;
   function F (I : Natural) return Natural
     with Subprogram_Variant => (Decreases => I + Nuke_Len (G.S) * 0);
   function F (I : Natural) return Natural is
     (if I = 0 then 0 else F (I - 1));
begin
   begin
      Put_Line ("F" & F (2)'Image);
   exception
      when E : Program_Error => Put_Line ("PE: " & Exception_Message (E));
   end;
   Put_Line ("G" & G.N'Image & " " & G.S (1));
end Opt_Pin_Contract_Decl;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: PE: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: G 5 a
--  TEST: run -gnatX0 -gnata -O2
--  OUTPUT: PE: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: G 5 a
