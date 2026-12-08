--  Review 9 fuzz (seed 100052) and review 8 (composite call result): a
--  plain record target assigned a part of itself (LN := LN.Left.Right):
--  the source is captured, and the pins are removed once the capture owns
--  its copy, before the target is finalized; Set_L (L, Id (L.Next)): the
--  pin of L's block for the actual of Id is removed when Id returns (its
--  result is a copy). No false Program_Error.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_R9_Plain_Target_Self is
   type Node is record
      K : Integer := 0;
      Left, Right : null or Node;
   end record;
   subtype List is null or Node;
   function Id (L : List) return List is (L);
   procedure Set_L (L : in out List; V : List) is
   begin
      L := V;
   end Set_L;
   LN : Node;
   L  : List;
begin
   LN := Node'(K => 1, Left => Node'(K => 2, Left => null,
                                     Right => Node'(K => 3, Left => null, Right => null)),
               Right => null);
   if LN.Left /= null and then LN.Left.Right /= null then
      LN := LN.Left.Right;
   end if;
   Put_Line ("LN.K =" & LN.K'Image);
   L := Node'(K => 1, Left => null,
              Right => Node'(K => 2, Left => null, Right => null));
   Set_L (L, Id (L.Right));
   Put_Line ("L.K =" & L.K'Image);
exception
   when E : others => Put_Line ("exc " & Exception_Information (E));
end Opt_R9_Plain_Target_Self;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: LN.K = 3
--  OUTPUT: L.K = 2

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: LN.K = 3
--  OUTPUT: L.K = 2
