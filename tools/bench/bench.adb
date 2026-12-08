--  Benchmark of the interference check (pins) of optional objects.
--
--    bench tree N : insert N pseudo-random keys in a binary search tree
--                   (recursive Insert with an in out formal), 10 recursive
--                   sums, a deep copy, release
--    bench list N : build a list of N nodes with a tail-recursive procedure
--                   (in out formal), sum it with a tail-recursive procedure
--                   (in formal and accumulator), release it
--
--  Prints the time of each phase and a checksum. Build it with the
--  compilers to compare (see run.sh). The clock is that of Ada.Calendar:
--  Ada.Real_Time would bring the tasking run time into the program, whose
--  pins would then be kept in the shared table of System.Optional_Pins
--  (see bench_tasks.adb for that case).

with Ada.Calendar;     use Ada.Calendar;
with Ada.Command_Line; use Ada.Command_Line;
with Ada.Text_IO;      use Ada.Text_IO;

procedure Bench is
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

   function Sum (T : null or Tree) return Long_Long_Integer is
     (if T = null then 0
      else Long_Long_Integer (T.Data) + Sum (T.Left) + Sum (T.Right));

   type Node is record
      Value : Integer := 0;
      Next  : null or Node;
   end record;

   procedure Build (L : in out null or Node; N : Natural) is
   begin
      if N > 0 then
         L := (Value => N, Next => null);
         Build (L.Next, N - 1);
      end if;
   end Build;

   procedure Sum_List (L : null or Node; Acc : in out Long_Long_Integer) is
   begin
      if L /= null then
         Acc := Acc + Long_Long_Integer (L.Value);
         Sum_List (L.Next, Acc);
      end if;
   end Sum_List;

   Start : Time;

   procedure Phase (Name : String) is
      D : constant Duration := Clock - Start;
   begin
      Put_Line (Name & ":" & Duration'Image (D));
      Start := Clock;
   end Phase;

   Kind : constant String  := Argument (1);
   N    : constant Natural := Natural'Value (Argument (2));
   Seed : Long_Long_Integer := 12345;
   Chk  : Long_Long_Integer := 0;

begin
   Start := Clock;

   if Kind = "tree" then
      declare
         X, Y : null or Tree;
      begin
         for I in 1 .. N loop
            Seed := (Seed * 1103515245 + 12345) mod 2**31;
            Insert (X, Integer (Seed mod 2**30));
         end loop;
         Phase ("insert");

         for I in 1 .. 10 loop
            Chk := Chk + Sum (X);
         end loop;
         Phase ("sum x10");

         Y := X;
         Phase ("copy");

         X := null;
         Y := null;
         Phase ("release");
      end;

   else
      declare
         L : null or Node;
      begin
         Build (L, N);
         Phase ("build");

         for I in 1 .. 10 loop
            Sum_List (L, Chk);
         end loop;
         Phase ("sum x10");

         L := null;
         Phase ("release");
      end;
   end if;

   Put_Line ("checksum" & Chk'Image);
end Bench;
