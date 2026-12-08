--  FALSE POSITIVE: assignment of a QUALIFIED aggregate (T'(...)) to an
--  optional object, a component of which calls a function with a
--  by-reference actual that is (a part of) the target. The function has
--  returned a copy before the store, yet Program_Error "optional object is
--  in use" is raised. The same statements with an unqualified aggregate
--  (cases 1, 3, 7) are fine (review6 fix "a" only covers those); variant
--  records (W1-style Shape'(Group, Id (X.Members.Next))) need the
--  qualification, so they always fail.
--  -gnatG (case 8): the pin of l._p made for the actual of Id (G..b) is
--  unpinned only in the finalizer of the block that also contains the
--  store "l._p := A..b._p", which first calls check_release (l._p).
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Pin_Fp_Qual_Agg is
   type Node is record
      V    : Integer;
      Next : null or Node;
   end record;
   function Len (N : null or Node) return Natural is
     (if N = null then 0 else 1 + Len (N.Next));
   function Id (N : null or Node) return null or Node is (N);
   L : null or Node;
   procedure Try (N : Positive) is
   begin
      L := (1, (2, (3, null)));
      case N is
         when 1 => L := (V => Len (L), Next => L.Next);
         when 2 => L := Node'(V => Len (L), Next => L.Next);
         when 3 => L := (Len (L), L.Next);
         when 4 => L := Node'(Len (L), L.Next);
         when 5 => L := (V => Len (L), Next => null);
         when 6 => L := Node'(V => Len (L), Next => null);
         when 7 => L := (V => 0, Next => Id (L.Next));
         when 8 => L := Node'(V => 0, Next => Id (L.Next));
         when 9 => L := (V => Len (L.Next), Next => null);
         when 10 => L := (V => Len (L.Next), Next => L.Next.Next);
         when others => null;
      end case;
      Put_Line (N'Image & ": ok");
   exception
      when E : Program_Error => Put_Line (N'Image & ": " & Exception_Message (E));
   end Try;
begin
   for I in 1 .. 10 loop
      Try (I);
   end loop;
end Opt_Pin_Fp_Qual_Agg;

--  Review7 item 12 (false positives): expected results after the fix; case 4
--  of call_actual_pin (a composite result) still pins (see the report).

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1: ok
--  OUTPUT:  2: ok
--  OUTPUT:  3: ok
--  OUTPUT:  4: ok
--  OUTPUT:  5: ok
--  OUTPUT:  6: ok
--  OUTPUT:  7: ok
--  OUTPUT:  8: ok
--  OUTPUT:  9: ok
--  OUTPUT:  10: ok

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1: ok
--  OUTPUT:  2: ok
--  OUTPUT:  3: ok
--  OUTPUT:  4: ok
--  OUTPUT:  5: ok
--  OUTPUT:  6: ok
--  OUTPUT:  7: ok
--  OUTPUT:  8: ok
--  OUTPUT:  9: ok
--  OUTPUT:  10: ok
