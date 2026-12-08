--  Corpus 2 (tools/review7/c/src/d13_tasks.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Producer/consumer simulation: two producer tasks generate jobs (records
--  with an optional payload list and an optional summary part), a protected
--  bounded buffer passes them by copy to three worker tasks, which build a
--  local BST from the payload, attach a summary and hand the job to a
--  protected collector indexed by job id. The main task prints the results
--  in id order (deterministic regardless of scheduling).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D13_Tasks is

   type Item is record
      V    : Integer;
      Next : null or Item;
   end record;
   subtype Payload is null or Item;

   type Summary is record
      Count, Sum, Min, Max, Height : Integer;
   end record;

   type Job is record
      Id      : Natural := 0;
      Data    : Payload;
      Result  : null or Summary;
   end record;

   type Tree is record
      Key         : Integer;
      Left, Right : null or Tree;
   end record;

   Jobs_Per_Producer : constant := 20;
   Total_Jobs        : constant := 2 * Jobs_Per_Producer;

   type Job_Ring is array (1 .. 4) of Job;

   protected Buffer is
      entry Put (J : Job);
      entry Get (J : out Job);
   private
      Ring  : Job_Ring;
      First : Positive := 1;
      Count : Natural := 0;
   end Buffer;

   protected body Buffer is
      entry Put (J : Job) when Count < Ring'Length is
         Slot : constant Positive := (First + Count - 1) mod Ring'Length + 1;
      begin
         Ring (Slot) := J;
         Count := Count + 1;
      end Put;

      entry Get (J : out Job) when Count > 0 is
      begin
         J := Ring (First);
         Ring (First).Data := null;     --  release the slot's storage now
         Ring (First).Result := null;
         First := First mod Ring'Length + 1;
         Count := Count - 1;
      end Get;
   end Buffer;

   type Job_Table is array (1 .. Total_Jobs) of Job;

   protected Collector is
      procedure Deposit (J : Job);
      entry Wait_All;
      function Get (Id : Positive) return Job;
   private
      Table : Job_Table;
      Done  : Natural := 0;
   end Collector;

   protected body Collector is
      procedure Deposit (J : Job) is
      begin
         Table (J.Id) := J;
         Done := Done + 1;
      end Deposit;

      entry Wait_All when Done = Total_Jobs is
      begin
         null;
      end Wait_All;

      function Get (Id : Positive) return Job is (Table (Id));
   end Collector;

   function Make_Payload (Seed, N : Natural) return Payload is
      P : Payload;
      S : Natural := Seed;
   begin
      for I in 1 .. N loop
         S := (S * 37 + 11) mod 101;
         P := Item'(S, P);
      end loop;
      return P;
   end Make_Payload;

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

   function Height (T : null or Tree) return Natural is
     (if T = null then 0 else 1 + Natural'Max (Height (T.Left), Height (T.Right)));

   task type Producer (Base : Natural);
   task body Producer is
   begin
      for I in 1 .. Jobs_Per_Producer loop
         Buffer.Put (Job'(Id     => Base + I,
                          Data   => Make_Payload (Base + I, 5 + (Base + I) mod 7),
                          Result => null));
      end loop;
   end Producer;

   Stop_Id : constant := 0;

   task type Worker;
   task body Worker is
      J : Job;
   begin
      loop
         Buffer.Get (J);
         exit when J.Id = Stop_Id;
         declare
            T   : null or Tree;
            Cur : Payload := J.Data;
            S   : Summary := (0, 0, Integer'Last, Integer'First, 0);
         begin
            while Cur /= null loop
               Insert (T, Cur.V);
               S.Count := S.Count + 1;
               S.Sum := S.Sum + Cur.V;
               S.Min := Integer'Min (S.Min, Cur.V);
               S.Max := Integer'Max (S.Max, Cur.V);
               Cur := Cur.Next;
            end loop;
            S.Height := Height (T);
            J.Result := S;
            J.Data := J.Data.Next;      --  keep only the tail
         end;
         Collector.Deposit (J);
      end loop;
   end Worker;

   Grand : Integer := 0;
begin
   declare
      P1 : Producer (0);
      P2 : Producer (Jobs_Per_Producer);
      W  : array (1 .. 3) of Worker;
   begin
      Collector.Wait_All;
      for I in W'Range loop
         Buffer.Put (Job'(Id => Stop_Id, others => <>));
      end loop;
   end;
   for Id in 1 .. Total_Jobs loop
      declare
         J : constant Job := Collector.Get (Id);
         Tail_Len : Natural := 0;
         Cur : Payload := J.Data;
      begin
         while Cur /= null loop
            Tail_Len := Tail_Len + 1;
            Cur := Cur.Next;
         end loop;
         Grand := Grand + J.Result.Sum;
         if Id mod 5 = 0 then
            Put_Line ("job" & Id'Image & " n" & J.Result.Count'Image
                      & " sum" & J.Result.Sum'Image & " min" & J.Result.Min'Image
                      & " max" & J.Result.Max'Image & " h" & J.Result.Height'Image
                      & " tail" & Tail_Len'Image);
         end if;
      end;
   end loop;
   Put_Line ("grand total" & Grand'Image);
end Opt_Corpus2_D13_Tasks;


--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: job 5 n 10 sum 664 min 15 max 97 h 5 tail 9
--  OUTPUT: job 10 n 8 sum 508 min 32 max 89 h 6 tail 7
--  OUTPUT: job 15 n 6 sum 380 min 18 max 97 h 5 tail 5
--  OUTPUT: job 20 n 11 sum 435 min 4 max 90 h 7 tail 10
--  OUTPUT: job 25 n 9 sum 281 min 0 max 91 h 6 tail 8
--  OUTPUT: job 30 n 7 sum 345 min 10 max 78 h 4 tail 6
--  OUTPUT: job 35 n 5 sum 295 min 26 max 94 h 3 tail 4
--  OUTPUT: job 40 n 10 sum 520 min 6 max 89 h 7 tail 9
--  OUTPUT: grand total 15663

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: job 5 n 10 sum 664 min 15 max 97 h 5 tail 9
--  OUTPUT: job 10 n 8 sum 508 min 32 max 89 h 6 tail 7
--  OUTPUT: job 15 n 6 sum 380 min 18 max 97 h 5 tail 5
--  OUTPUT: job 20 n 11 sum 435 min 4 max 90 h 7 tail 10
--  OUTPUT: job 25 n 9 sum 281 min 0 max 91 h 6 tail 8
--  OUTPUT: job 30 n 7 sum 345 min 10 max 78 h 4 tail 6
--  OUTPUT: job 35 n 5 sum 295 min 26 max 94 h 3 tail 4
--  OUTPUT: job 40 n 10 sum 520 min 6 max 89 h 7 tail 9
--  OUTPUT: grand total 15663

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: job 5 n 10 sum 664 min 15 max 97 h 5 tail 9
--  OUTPUT: job 10 n 8 sum 508 min 32 max 89 h 6 tail 7
--  OUTPUT: job 15 n 6 sum 380 min 18 max 97 h 5 tail 5
--  OUTPUT: job 20 n 11 sum 435 min 4 max 90 h 7 tail 10
--  OUTPUT: job 25 n 9 sum 281 min 0 max 91 h 6 tail 8
--  OUTPUT: job 30 n 7 sum 345 min 10 max 78 h 4 tail 6
--  OUTPUT: job 35 n 5 sum 295 min 26 max 94 h 3 tail 4
--  OUTPUT: job 40 n 10 sum 520 min 6 max 89 h 7 tail 9
--  OUTPUT: grand total 15663

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: job 5 n 10 sum 664 min 15 max 97 h 5 tail 9
--  OUTPUT: job 10 n 8 sum 508 min 32 max 89 h 6 tail 7
--  OUTPUT: job 15 n 6 sum 380 min 18 max 97 h 5 tail 5
--  OUTPUT: job 20 n 11 sum 435 min 4 max 90 h 7 tail 10
--  OUTPUT: job 25 n 9 sum 281 min 0 max 91 h 6 tail 8
--  OUTPUT: job 30 n 7 sum 345 min 10 max 78 h 4 tail 6
--  OUTPUT: job 35 n 5 sum 295 min 26 max 94 h 3 tail 4
--  OUTPUT: job 40 n 10 sum 520 min 6 max 89 h 7 tail 9
--  OUTPUT: grand total 15663
