--  FALSE POSITIVE: a procedure call whose actual is computed by a function
--  call that takes a part of an optional by reference, the procedure
--  then replacing that optional (through its own in out formal, i.e. "via
--  the formal"). The inner function has returned (a scalar / a copy)
--  before the procedure body runs, so no reference into the old value is
--  in use, yet Program_Error "optional object is in use" is raised (cases
--  1-4, 7). -gnatp: all ok. Natural forms: Push (S, Sum (S.Next));
--  Truncate (H, Length (H.Next)); Rotate_By (T, Height (T.Left) - ...).
--  -gnatG (W6 form "Set_Len (L, Len (L.Next))"): the actual of Len is
--  wrapped in "do P := l._p; pin (P); G := P; in P end .all.next" and G is
--  unpinned only in the finalizer of the block enclosing the whole
--  call statement, i.e. after Set_Len has executed T := ... whose
--  check_release (l._p) raises.
--  Assignments (cases 5, 6) are fine.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Pin_Fp_Call_Actual_Pin is
   type Node is record
      V    : Integer;
      Next : null or Node;
   end record;
   subtype List is null or Node;
   function Len (N : List) return Natural is
     (if N = null then 0 else 1 + Len (N.Next));
   function Id (N : List) return List is (N);
   procedure Set (T : in out List; V : Node) is begin T := V; end Set;
   procedure Set_Len (T : in out List; N : Natural) is begin T := Node'(N, null); end Set_Len;
   procedure Set_L (T : in out List; V : List) is begin T := V; end Set_L;
   L : List;
   procedure Try (N : Positive) is
   begin
      L := (1, (2, (3, null)));
      case N is
         when 1 => Set (L, Node'(Len (L.Next), null));
         when 2 => Set (L, (Len (L.Next), null));
         when 3 => Set_Len (L, Len (L.Next));
         when 4 => Set_L (L, Id (L.Next));
         when 5 => L.Next := Node'(Len (L.Next.Next), null);
         when 6 => L.Next := (Len (L.Next.Next), null);
         when 7 => Set_L (L.Next, Node'(Len (L.Next.Next), null));
         when others => null;
      end case;
      Put_Line (N'Image & ": ok");
   exception
      when E : Program_Error => Put_Line (N'Image & ": " & Exception_Message (E));
   end Try;
begin
   for I in 1 .. 7 loop
      Try (I);
   end loop;
end Opt_Pin_Fp_Call_Actual_Pin;

--  Review7 item 12 (false positives): expected results after the fix; case 4
--  (a composite result) since review 9: the pin is removed when Id returns.

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1: ok
--  OUTPUT:  2: ok
--  OUTPUT:  3: ok
--  OUTPUT:  4: ok
--  OUTPUT:  5: ok
--  OUTPUT:  6: ok
--  OUTPUT:  7: ok

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1: ok
--  OUTPUT:  2: ok
--  OUTPUT:  3: ok
--  OUTPUT:  4: ok
--  OUTPUT:  5: ok
--  OUTPUT:  6: ok
--  OUTPUT:  7: ok
