--  Review 4, item 2: legal neighbours of opt_nat_lib_inst.adb. Containers
--  copy their elements with assignments, and Ada.Task_Attributes allocates
--  a copy of a value that does not fit in an address: no use after free,
--  no double free, no leak, and the controlled payloads are finalized.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Vectors;
with Ada.Task_Attributes;
with Opt_Count;

procedure Opt_Nat_Lib_Inst_Ok is
   type Node is record
      D    : Integer := 0;
      P    : Opt_Count.Item;
      Next : null or Node;
   end record;
   type Elem is record
      K : Integer := 0;
      O : null or Node;
   end record;

   function Mk (K : Integer) return Elem is
     (K => K, O => Node'(D => K, P => <>,
                        Next => Node'(D => K + 1, P => <>, Next => null)));

   package Vecs is new Ada.Containers.Vectors (Positive, Elem);
   package Attrs is new Ada.Task_Attributes (Elem, (0, null));
begin
   declare
      V : Vecs.Vector;
      E : Elem := Mk (1);
   begin
      for J in 1 .. 20 loop
         V.Append (Mk (J));
      end loop;
      V.Insert (1, E);
      E.O := null;
      V.Delete (5);
      Attrs.Set_Value (V (1));
      V (1).O.Next.D := 0;
      Put_Line (V.Length'Image & V (1).O.Next.D'Image & V (20).O.D'Image
                & Attrs.Value.O.Next.D'Image);
      Attrs.Reinitialize;
      Put_Line (Boolean'Image (Attrs.Value.O = null));
   end;
   Put_Line (Opt_Count.Live'Image);
end Opt_Nat_Lib_Inst_Ok;

--  TEST: run -gnatX0
--  WITH: support/opt_count.ads support/opt_count.adb
--  VALGRIND-TASKING
--  OUTPUT:  20 0 20 2
--  OUTPUT: TRUE
--  OUTPUT:  0
