--  Non-interference corpus (review6/corpus/src/c24_tasks.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Worker tasks, each owning optional local structures (a work list and a
--  result tree); work items are passed by copy through entry parameters
--  (records that contain optionals); results are returned through an out
--  parameter of an entry. No optional object is shared between tasks.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C24_Tasks is

   type Job is record
      Id    : Positive;
      Data  : null or Job;      --  a chain of sub-jobs
      Value : Integer;
   end record;

   type Tree is record
      Key         : Integer;
      Left, Right : null or Tree;
   end record;

   function Chain (Id, N : Positive) return Job is
     (Job'(Id => Id, Value => N,
           Data => (if N = 1 then null else Chain (Id, N - 1))));

   function Sum (J : null or Job) return Integer is
     (if J = null then 0 else J.Value + Sum (J.Data));

   procedure Insert (T : in out null or Tree; K : Integer) is
   begin
      if T = null then
         T := Tree'(K, null, null);
      elsif K < T.Key then
         Insert (T.Left, K);
      else
         Insert (T.Right, K);
      end if;
   end Insert;

   function Size (T : null or Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   task type Worker is
      entry Submit (J : Job);
      entry Result (Total : out Integer; Nodes : out Natural; Last : out Job);
   end Worker;

   task body Worker is
      Pending : null or Job;
      Results : null or Tree;
      Total   : Integer := 0;
   begin
      for Round in 1 .. 3 loop
         accept Submit (J : Job) do
            Pending := J;
         end Submit;
         declare
            Cur : null or Job := Pending;
         begin
            while Cur /= null loop
               Insert (Results, Cur.Value * Cur.Id);
               Cur := Cur.Data;
            end loop;
         end;
         Total := Total + Sum (Pending);
         Pending.Data := null;
      end loop;
      accept Result (Total : out Integer; Nodes : out Natural; Last : out Job)
      do
         Total := Worker.Total;
         Nodes := Size (Results);
         Last := Pending;
      end Result;
      Results := null;
   end Worker;

   Workers : array (1 .. 3) of Worker;
   T       : Integer;
   N       : Natural;
   L       : Job := (1, null, 0);
begin
   for Round in 1 .. 3 loop
      for I in Workers'Range loop
         Workers (I).Submit (Chain (I, Round + I));
      end loop;
   end loop;
   for I in Workers'Range loop
      Workers (I).Result (T, N, L);
      Put_Line ("worker" & I'Image & ": total" & T'Image & " nodes" & N'Image
                & " last" & L.Value'Image
                & " chained " & Boolean'Image (L.Data /= null));
   end loop;
end Opt_Corpus_C24_Tasks;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: worker 1: total 19 nodes 9 last 4 chained FALSE
--  OUTPUT: worker 2: total 31 nodes 12 last 5 chained FALSE
--  OUTPUT: worker 3: total 46 nodes 15 last 6 chained FALSE

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: worker 1: total 19 nodes 9 last 4 chained FALSE
--  OUTPUT: worker 2: total 31 nodes 12 last 5 chained FALSE
--  OUTPUT: worker 3: total 46 nodes 15 last 6 chained FALSE

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: worker 1: total 19 nodes 9 last 4 chained FALSE
--  OUTPUT: worker 2: total 31 nodes 12 last 5 chained FALSE
--  OUTPUT: worker 3: total 46 nodes 15 last 6 chained FALSE

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: worker 1: total 19 nodes 9 last 4 chained FALSE
--  OUTPUT: worker 2: total 31 nodes 12 last 5 chained FALSE
--  OUTPUT: worker 3: total 46 nodes 15 last 6 chained FALSE
