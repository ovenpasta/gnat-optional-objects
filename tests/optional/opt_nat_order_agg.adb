--  Evaluation order (review 3, finding 1) with an array aggregate with an
--  others choice as the source, which takes its bounds from the target: a
--  slice (whose bounds are evaluated first) or a component whose subtype
--  depends on a discriminant (whose constraint is evaluated first).
--  Constraint_Error if the target no longer exists, no invalid access.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Nat_Order_Agg is
   type Vec is array (1 .. 4) of Integer;
   subtype Len is Natural range 0 .. 10;
   type Rec (L : Len := 3) is record
      S : String (1 .. L);
   end record;
   type Tree is record
      V    : Vec := (others => 0);
      R    : Rec;
      Left : null or Tree;
   end record;
   X : null or Tree;
   function Nuke (V : Integer) return Integer is
   begin
      X := null;
      return V;
   end Nuke;
   function Nuke_C return Character is
   begin
      X := null;
      return 'z';
   end Nuke_C;
   function Replace (V : Integer) return Integer is
   begin
      X := Tree'(V => (others => 2), R => (L => 5, S => "abcde"), Left => null);
      return V;
   end Replace;
   I : Integer := 1;
begin
   for K in 1 .. 4 loop
      X := Tree'(V => (others => 1), R => (L => 3, S => "abc"), Left => null);
      begin
         case K is
            when 1 => X.V (1 .. 2) := (others => Nuke (5));
            when 2 => X.V (I .. 2) := (others => Nuke (5));
            when 3 => raise Constraint_Error;
            --  X.R.S := (others => Nuke_C) is now rejected by the verifier
            --  of the interference check (see opt_pin_fact_agg_reject.adb)
            when others => X.V (I .. 3) := (others => Replace (7));
         end case;
         Put_Line (K'Image & " no exception" & X.V (1)'Image);
      exception
         when Constraint_Error => Put_Line (K'Image & " CE");
      end;
   end loop;
end Opt_Nat_Order_Agg;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 CE
--  OUTPUT:  2 CE
--  OUTPUT:  3 CE
--  OUTPUT:  4 no exception 7
