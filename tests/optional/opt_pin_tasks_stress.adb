--  Interference check (pins) across tasks, stress test (review6 item 12):
--  several tasks pin, unpin and release optional objects at the same time
--  in the shared pin table: each worker builds, walks, copies and releases
--  its own trees (recursive calls with by-reference formals, pinned), and
--  all of them update and read a shared tree in protected actions (pins
--  taken inside protected actions), where an interfering release of a
--  pinned part raises Program_Error inside the protected action. The
--  totals do not depend on the interleaving.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Tasks_Stress is
   type Node is record
      Data        : Integer := 0;
      Left, Right : null or Node;
   end record;

   procedure Insert (T : in out null or Node; V : Integer) is
   begin
      if T = null then
         T := Node'(Data => V, Left => null, Right => null);
      elsif V < T.Data then
         Insert (T.Left, V);
      else
         Insert (T.Right, V);
      end if;
   end Insert;

   function Sum (T : null or Node) return Integer is
     (if T = null then 0 else T.Data + Sum (T.Left) + Sum (T.Right));

   function Count (T : null or Node) return Integer is
     (if T = null then 0 else 1 + Count (T.Left) + Count (T.Right));

   Shared : null or Node;

   procedure Clobber (T : in out Node) is
   begin
      Shared := null;   --  releases the block that holds T: Program_Error
      T.Data := -1;
   end Clobber;

   protected Guard is
      procedure Add (V : Integer);
      procedure Interfere;
      function Total return Integer;
      function Size return Integer;
      function Refused return Integer;
   private
      Refusals : Natural := 0;
   end Guard;

   protected body Guard is
      procedure Add (V : Integer) is
      begin
         Insert (Shared, V);
      end Add;

      procedure Interfere is
      begin
         if Shared /= null then
            Clobber (Shared);
         end if;
      exception
         when Program_Error => Refusals := Refusals + 1;
      end Interfere;

      function Total return Integer is (Sum (Shared));
      function Size return Integer is (Count (Shared));
      function Refused return Integer is (Refusals);
   end Guard;

   Workers    : constant := 4;
   Iterations : constant := 3000;

   Results : array (1 .. Workers) of Integer := (others => 0);
   pragma Volatile_Components (Results);

   task type Worker (Id : Positive);

   task body Worker is
      Own, Copy : null or Node;
      Acc       : Integer := 0;
      Seed      : Integer := Id;
   begin
      for I in 1 .. Iterations loop
         for K in 1 .. 5 loop
            Seed := (Seed * 1103 + 12345) mod 1000;
            Insert (Own, Seed);
         end loop;
         Acc := Acc + Sum (Own) mod 1000;
         if I mod 7 = 0 then
            Copy := Own;
            Acc := Acc + Count (Copy);
            Own := null;
            Copy := null;
         end if;
         Guard.Add ((Id * 7919 + I * 104_729) mod 100_003);
         if I mod 25 = 0 then
            Guard.Interfere;
            Acc := Acc + (if Guard.Total > 0 then 1 else 0);
         end if;
      end loop;
      Results (Id) := Acc;
   end Worker;

begin
   declare
      W1 : Worker (1);
      W2 : Worker (2);
      W3 : Worker (3);
      W4 : Worker (4);
   begin
      null;
   end;
   for J in Results'Range loop
      Put_Line ("worker" & J'Image & ":" & Results (J)'Image);
   end loop;
   Put_Line ("shared size" & Guard.Size'Image & ", refused" & Guard.Refused'Image);
   Shared := null;
end Opt_Pin_Tasks_Stress;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: worker 1: 1536684
--  OUTPUT: worker 2: 1556378
--  OUTPUT: worker 3: 1602072
--  OUTPUT: worker 4: 1580766
--  OUTPUT: shared size 12000, refused 480

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: worker 1: 1536684
--  OUTPUT: worker 2: 1556378
--  OUTPUT: worker 3: 1602072
--  OUTPUT: worker 4: 1580766
--  OUTPUT: shared size 12000, refused 480
