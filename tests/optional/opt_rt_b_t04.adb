--  Run time of the interference check, ported from tools/review8/b/t04.adb
--  (review 8 run-time stress programs).

pragma Locking_Policy (Concurrent_Readers_Locking);
--  Protected functions (concurrent readers): several tasks walk the same
--  shared tree (degenerate: a list of depth D > 64, so each walker holds
--  > 64 pins and its table grows) under the shared read lock, while other
--  tasks churn: build, walk and release (explicitly and implicitly) their
--  own trees (Check_Release and Detach scanning the tables of the walkers,
--  with colliding buckets, while they grow and shrink).
--  Expected (deterministic): no Program_Error anywhere, every walk returns
--  the same total, the shared tree is released at the end.
--    readers: walks 4000 bad 0 PE 0
--    churn: PE 0
--    end ok
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Rt_B_T04 is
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

   D : constant := 150;
   Shared : null or Node;
   Expected : Integer;

   protected Guard is
      function Total return Integer;
   end Guard;
   protected body Guard is
      function Total return Integer is (Sum (Shared));
   end Guard;

   type Which is (Walks, Bad, PE_R, PE_C);
   type Counts is array (Which) of Natural;
   protected Counter is
      procedure Inc (W : Which);
      function Get (W : Which) return Natural;
   private
      C : Counts := (others => 0);
   end Counter;
   protected body Counter is
      procedure Inc (W : Which) is begin C (W) := C (W) + 1; end Inc;
      function Get (W : Which) return Natural is (C (W));
   end Counter;

   task type Reader;
   task body Reader is
   begin
      for I in 1 .. 1000 loop
         begin
            if Guard.Total /= Expected then
               Counter.Inc (Bad);
            end if;
            Counter.Inc (Walks);
         exception
            when Program_Error => Counter.Inc (PE_R);
         end;
      end loop;
   end Reader;

   type Base is tagged record
      I : Integer := 0;
   end record;
   type Ext is new Base with record
      O : null or Node;
   end record;

   task type Churn (Id : Positive);
   task body Churn is
      Own : null or Node;
      E   : Ext;
      S   : Integer := 0;
   begin
      for I in 1 .. 400 loop
         begin
            for K in 1 .. 20 loop
               Insert (Own, (K * 37 + I + Id) mod 101);
            end loop;
            S := S + Sum (Own);
            Own := null;                      --  Check_Release
            E := (I => I, O => Node'(Data => I, Left => null, Right => null));
            Insert (E.O, I + 1);
            E := (I => 0, O => null);         --  Detach of the old E.O
         exception
            when Program_Error => Counter.Inc (PE_C);
         end;
      end loop;
   end Churn;

begin
   for V in 1 .. D loop
      Insert (Shared, V);   --  degenerate: depth D
   end loop;
   Expected := Sum (Shared);
   declare
      R1, R2, R3, R4 : Reader;
      C1 : Churn (1); C2 : Churn (2); C3 : Churn (3);
   begin
      null;
   end;
   Put_Line ("readers: walks" & Counter.Get (Walks)'Image & " bad" & Counter.Get (Bad)'Image
             & " PE" & Counter.Get (PE_R)'Image);
   Put_Line ("churn: PE" & Counter.Get (PE_C)'Image);
   Shared := null;
   Put_Line ("end ok");
end Opt_Rt_B_T04;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: readers: walks 4000 bad 0 PE 0
--  OUTPUT: churn: PE 0
--  OUTPUT: end ok
