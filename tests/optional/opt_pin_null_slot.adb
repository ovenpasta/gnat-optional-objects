--  Interference check (pins), review7 A4: a shared slot (two dereferences
--  of the same name in a region) or a loop slot whose pointer and slot are
--  both null (the first dereference not evaluated yet, or the block
--  released by a call) must still raise Constraint_Error: the access check
--  is made whatever the slot holds. With a component at a large offset,
--  the old code read (or wrote) unrelated memory at null + offset.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Null_Slot is
   type Big is record
      Pad : String (1 .. 16#401000#);
      T   : String (1 .. 4) := "abcd";
   end record;
   Y : null or Big;

   function Kill return Character is
   begin
      Y := null;
      return 'a';
   end Kill;

   procedure Kill_P is
   begin
      Y := null;
   end Kill_P;

   R : String (1 .. 3);
   C : Character;
begin
   for N in 1 .. 3 loop
      Y := (Pad => <>, T => "abcd");
      begin
         case N is
            when 1 =>
               R := (Kill, Y.T (2), Y.T (3));
               Put_Line ("read " & R);
            when 2 =>
               for I in 1 .. 2 loop
                  C := Y.T (I);
                  Kill_P;
               end loop;
               Put_Line ("read " & C);
            when others =>
               Y.T (1) := Kill;
               Y.T (2) := 'w';
               Put_Line ("written");
         end case;
      exception
         when Constraint_Error => Put_Line (N'Image & " CE ok");
         when Program_Error    => Put_Line (N'Image & " PE ok");
      end;
   end loop;
end Opt_Pin_Null_Slot;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 CE ok
--  OUTPUT:  2 CE ok
--  OUTPUT:  3 CE ok

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 CE ok
--  OUTPUT:  2 CE ok
--  OUTPUT:  3 CE ok
