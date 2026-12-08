--  Interference check (pins) with tasking: the pins of all the tasks are
--  kept in the shared table (with tasking, see System.Optional_Pins).
--  Several tasks build and traverse their own trees with recursive
--  procedures (pins in each task, the stripes of the table growing on the
--  heap and given back), a protected object updates a part of an optional
--  object through a by-reference formal in a protected action, and a task
--  releases an optional object of its own while the other ones hold pins on
--  other blocks (no interference between tasks: Program_Error only within
--  the task).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Pin_Tasking is
   type Tree is record
      Data        : Integer := 0;
      Left, Right : null or Tree;
   end record;

   procedure Insert (T : in out null or Tree; D : Integer) is
   begin
      if T = null then
         T := (Data => D, others => <>);
      elsif D < T.Data then
         Insert (T.Left, D);
      else
         Insert (T.Right, D);
      end if;
   end Insert;

   function Sum (T : null or Tree) return Integer is
     (if T = null then 0 else T.Data + Sum (T.Left) + Sum (T.Right));

   Shared : null or Tree;

   protected Guard is
      procedure Add (V : Integer);
      function Total return Integer;
   end Guard;

   protected body Guard is
      procedure Add (V : Integer) is
      begin
         Insert (Shared, V);
         Shared.Data := Shared.Data + 0;
      end Add;

      function Total return Integer is (Sum (Shared));
   end Guard;

   task type Worker (Id : Natural);

   task body Worker is
      T   : null or Tree;
      Bad : Boolean := False;

      procedure Nuke is
      begin
         T := null;
      end Nuke;

      procedure Visit (A : in out Tree) is
      begin
         Nuke;
         A.Data := 0;
      end Visit;

   begin
      for I in 1 .. 200 loop
         Insert (T, (I * 7919 + Id) mod 1000);
      end loop;

      for I in 1 .. 20 loop
         Guard.Add (Id * 100 + I);
      end loop;

      begin
         Visit (T.Left);
      exception
         when Program_Error =>
            Bad := True;
      end;

      if Sum (T) > 0 and then Bad then
         Put_Line ("worker ok");
      end if;

      T := null;
   end Worker;

begin
   declare
      W1 : Worker (1);
      W2 : Worker (2);
      W3 : Worker (3);
   begin
      null;
   end;

   Put_Line ("total" & Guard.Total'Image);
   Shared := null;
end Opt_Pin_Tasking;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: worker ok
--  OUTPUT: worker ok
--  OUTPUT: worker ok
--  OUTPUT: total 12630

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: worker ok
--  OUTPUT: worker ok
--  OUTPUT: worker ok
--  OUTPUT: total 12630
