--  Benchmark of the interference check (pins) of optional objects, with
--  tasking (the shared pin table of System.Optional_Pins): the workloads of
--  bench.adb run by T tasks at the same time, each on its own structures.
--
--    bench_tasks tree N T : each task inserts N pseudo-random keys in its
--                           own tree, sums it 10 times, copies it and
--                           releases both
--    bench_tasks list N T : each task builds a list of N nodes, sums it 10
--                           times and releases it
--
--  With T = 1, tasking is only initialised: one task runs the workload of
--  bench.adb (compare with bench.adb to see the cost of the shared table).
--  Prints the phase times of task 1, the wall time of the whole run and a
--  checksum (the sum of the checksums of the tasks).

with Ada.Command_Line; use Ada.Command_Line;
with Ada.Real_Time;    use Ada.Real_Time;
with Ada.Text_IO;      use Ada.Text_IO;

procedure Bench_Tasks is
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

   Kind  : constant String   := Argument (1);
   N     : constant Natural  := Natural'Value (Argument (2));
   Tasks : constant Positive := Positive'Value (Argument (3));

   Max_Phases : constant := 4;
   type Phase_Times is array (1 .. Max_Phases) of Duration;

   protected Results is
      procedure Add (Id : Positive; Chk : Long_Long_Integer; T : Phase_Times);
      function Total return Long_Long_Integer;
      function First return Phase_Times;
   private
      Sum_Chk : Long_Long_Integer := 0;
      Times_1 : Phase_Times := (others => 0.0);
   end Results;

   protected body Results is
      procedure Add (Id : Positive; Chk : Long_Long_Integer; T : Phase_Times)
      is
      begin
         Sum_Chk := Sum_Chk + Chk;
         if Id = 1 then
            Times_1 := T;
         end if;
      end Add;
      function Total return Long_Long_Integer is (Sum_Chk);
      function First return Phase_Times is (Times_1);
   end Results;

   task type Worker (Id : Positive) with Storage_Size => 2 ** 30;
   --  The list workload recurses to a depth of N

   task body Worker is
      Start : Time := Clock;
      Times : Phase_Times := (others => 0.0);
      Seed  : Long_Long_Integer := 12345;
      Chk   : Long_Long_Integer := 0;

      procedure Phase (P : Positive) is
      begin
         Times (P) := To_Duration (Clock - Start);
         Start := Clock;
      end Phase;

   begin
      if Kind = "tree" then
         declare
            X, Y : null or Tree;
         begin
            for I in 1 .. N loop
               Seed := (Seed * 1103515245 + 12345) mod 2**31;
               Insert (X, Integer (Seed mod 2**30));
            end loop;
            Phase (1);

            for I in 1 .. 10 loop
               Chk := Chk + Sum (X);
            end loop;
            Phase (2);

            Y := X;
            Phase (3);

            X := null;
            Y := null;
            Phase (4);
         end;

      else
         declare
            L : null or Node;
         begin
            Build (L, N);
            Phase (1);

            for I in 1 .. 10 loop
               Sum_List (L, Chk);
            end loop;
            Phase (2);

            L := null;
            Phase (3);
         end;
      end if;

      Results.Add (Id, Chk, Times);
   end Worker;

   Wall : constant Time := Clock;

begin
   declare
      subtype Ids is Positive range 1 .. Tasks;
      type Worker_Access is access Worker;
      P : array (Ids) of Worker_Access;
   begin
      for I in Ids loop
         P (I) := new Worker (I);
      end loop;

      for I in Ids loop
         while not P (I)'Terminated loop
            delay 0.001;
         end loop;
      end loop;
   end;

   declare
      T : constant Phase_Times := Results.First;
   begin
      if Kind = "tree" then
         Put_Line ("insert:" & T (1)'Image);
         Put_Line ("sum x10:" & T (2)'Image);
         Put_Line ("copy:" & T (3)'Image);
         Put_Line ("release:" & T (4)'Image);
      else
         Put_Line ("build:" & T (1)'Image);
         Put_Line ("sum x10:" & T (2)'Image);
         Put_Line ("release:" & T (3)'Image);
      end if;
   end;

   Put_Line ("wall:" & Duration'Image (To_Duration (Clock - Wall)));
   Put_Line ("checksum" & Results.Total'Image);
end Bench_Tasks;
