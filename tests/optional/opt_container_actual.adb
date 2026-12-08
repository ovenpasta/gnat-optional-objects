--  An optional subtype as the actual of the element type of containers
--  (Vectors, Doubly_Linked_Lists, Ordered_Maps): the elements are copied,
--  moved and finalized by the container (the wrapper is a controlled
--  record type). The element is named through Element, First_Element or
--  Reference (1).Element (an access value designating an optional object,
--  dereferenced implicitly); "X (1).Next" (an overloaded generalized
--  indexing as the prefix of a component of the designated value) is not
--  supported yet (rejected: "undefined selector for overloaded prefix").

with Ada.Containers.Vectors;
with Ada.Containers.Indefinite_Holders;
with Ada.Containers.Doubly_Linked_Lists;
with Ada.Containers.Ordered_Maps;
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Container_Actual is
   type Node is record
      K    : Integer;
      Next : null or Node;
   end record;
   subtype Opt_Node is null or Node;
   subtype Id is Positive;
   package V is new Ada.Containers.Vectors (Id, Opt_Node);
   package L is new Ada.Containers.Doubly_Linked_Lists (Opt_Node);
   package M is new Ada.Containers.Ordered_Maps (Integer, Opt_Node);
   X : V.Vector;
   Y : L.List;
   Z : M.Map;
   N : Opt_Node := Node'(K => 1, Next => Node'(K => 2, Next => null));
begin
   X.Append (N);
   X.Append (null);
   X.Append (Node'(K => 3, Next => null));
   for I in 1 .. 20 loop
      X.Append (N);
   end loop;
   Put_Line (X.Length'Image & X.Reference (1).Element.Next.K'Image & Boolean'Image (X (2) = null));
   X.Reference (1).Element.Next.K := 22;
   Put_Line (X.Reference (1).Element.Next.K'Image & N.Next.K'Image);
   Y.Append (N);
   Z.Insert (5, X (3));
   Put_Line (Z.Element (5).K'Image & Y.First_Element.K'Image);
   X.Delete_First;
   X.Clear;
end Opt_Container_Actual;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  23 2TRUE
--  OUTPUT:  22 2
--  OUTPUT:  3 1
--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  23 2TRUE
--  OUTPUT:  22 2
--  OUTPUT:  3 1
--  TEST: run -gnatX0 -gnatp
--  VALGRIND
--  OUTPUT:  23 2TRUE
--  OUTPUT:  22 2
--  OUTPUT:  3 1
--  TEST: run -gnatX0 -gnatp -O2
--  VALGRIND
--  OUTPUT:  23 2TRUE
--  OUTPUT:  22 2
--  OUTPUT:  3 1
--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT-LINE: rejected: 0
