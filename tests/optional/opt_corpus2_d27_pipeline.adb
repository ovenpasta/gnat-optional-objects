--  Corpus 2 (tools/review7/c/src/d27_pipeline.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Three-stage task pipeline: a producer builds Order records (with an
--  optional chain of order lines and an optional discount record) and puts
--  them into a protected bounded buffer; a pricer task takes them, prices
--  each line in place and passes the order through a rendezvous (entry
--  with in out parameter) to a collector task, which keeps a sorted
--  optional list of totals. All optionals are task-local or copied through
--  protected operations / entry parameters.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D27_Pipeline is

   type Order_Line is record
      Sku   : Positive;
      Qty   : Positive;
      Price : Natural := 0;
      Next  : null or Order_Line;
   end record;

   type Discount is record
      Percent : Natural;
   end record;

   type Order is record
      Id    : Natural := 0;
      Lines : null or Order_Line;
      Disc  : null or Discount;
      Total : Natural := 0;
      Last  : Boolean := False;
   end record;

   Capacity : constant := 3;
   type Order_Array is array (1 .. Capacity) of Order;

   protected Buffer is
      entry Put (O : Order);
      entry Get (O : out Order);
   private
      Slots : Order_Array;
      Head  : Positive := 1;
      Count : Natural := 0;
   end Buffer;

   protected body Buffer is
      entry Put (O : Order) when Count < Capacity is
      begin
         Slots ((Head + Count - 1) mod Capacity + 1) := O;
         Count := Count + 1;
      end Put;

      entry Get (O : out Order) when Count > 0 is
      begin
         O := Slots (Head);
         Slots (Head) := (others => <>);     --  release the copy
         Head := Head mod Capacity + 1;
         Count := Count - 1;
      end Get;
   end Buffer;

   task Producer;
   task Pricer;
   task Collector is
      entry Deliver (O : in out Order);
      entry Report (Count : out Natural; Grand : out Natural);
   end Collector;

   function Make_Lines (Id, N : Natural) return null or Order_Line is
     (if N = 0 then null
      else Order_Line'(Sku => 1 + (Id * 7 + N) mod 5, Qty => 1 + N mod 3,
                       Price => 0, Next => Make_Lines (Id, N - 1)));

   task body Producer is
   begin
      for I in 1 .. 12 loop
         Buffer.Put (Order'(Id => I, Lines => Make_Lines (I, I mod 4 + 1),
                            Disc => (if I mod 3 = 0 then Discount'(Percent => 10)
                                     else null),
                            Total => 0, Last => False));
      end loop;
      Buffer.Put (Order'(Last => True, others => <>));
   end Producer;

   Price_List : constant array (1 .. 5) of Natural := [100, 250, 75, 40, 990];

   task body Pricer is
      O : Order;
      procedure Price_All (L : in out null or Order_Line; Sum : in out Natural) is
      begin
         if L /= null then
            L.Price := Price_List (L.Sku) * L.Qty;
            Sum := Sum + L.Price;
            Price_All (L.Next, Sum);
         end if;
      end Price_All;
   begin
      loop
         Buffer.Get (O);
         if not O.Last then
            O.Total := 0;
            Price_All (O.Lines, O.Total);
            if O.Disc /= null then
               O.Total := O.Total - O.Total * O.Disc.Percent / 100;
               O.Disc := null;                 --  consumed
            end if;
         end if;
         Collector.Deliver (O);
         exit when O.Last;
      end loop;
   end Pricer;

   task body Collector is
      type Entry_T is record
         Id, Total : Natural;
         Next      : null or Entry_T;
      end record;
      Sorted : null or Entry_T;
      N, Sum : Natural := 0;
      Done   : Boolean := False;

      procedure Insert (L : in out null or Entry_T; Id, Total : Natural) is
      begin
         if L = null or else Total > L.Total then
            L := Entry_T'(Id, Total, L);
         else
            Insert (L.Next, Id, Total);
         end if;
      end Insert;
   begin
      while not Done loop
         accept Deliver (O : in out Order) do
            if O.Last then
               Done := True;
            else
               Insert (Sorted, O.Id, O.Total);
               N := N + 1;
               Sum := Sum + O.Total;
               O.Lines := null;             --  give the lines back emptied
            end if;
         end Deliver;
      end loop;
      declare
         Cur : null or Entry_T := Sorted;
         Rank : Natural := 0;
      begin
         while Cur /= null and then Rank < 5 loop
            Rank := Rank + 1;
            Put_Line ("rank" & Rank'Image & ": order" & Cur.Id'Image
                      & " total" & Cur.Total'Image);
            Cur := Cur.Next;
         end loop;
      end;
      accept Report (Count : out Natural; Grand : out Natural) do
         Count := N;
         Grand := Sum;
      end Report;
   end Collector;

   Count, Grand : Natural;
begin
   Collector.Report (Count, Grand);
   Put_Line ("orders" & Count'Image & " grand total" & Grand'Image);
end Opt_Corpus2_D27_Pipeline;


--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: rank 1: order 11 total 3650
--  OUTPUT: rank 2: order 1 total 3050
--  OUTPUT: rank 3: order 6 total 2835
--  OUTPUT: rank 4: order 9 total 2052
--  OUTPUT: rank 5: order 4 total 1980
--  OUTPUT: orders 12 grand total 18831

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: rank 1: order 11 total 3650
--  OUTPUT: rank 2: order 1 total 3050
--  OUTPUT: rank 3: order 6 total 2835
--  OUTPUT: rank 4: order 9 total 2052
--  OUTPUT: rank 5: order 4 total 1980
--  OUTPUT: orders 12 grand total 18831

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: rank 1: order 11 total 3650
--  OUTPUT: rank 2: order 1 total 3050
--  OUTPUT: rank 3: order 6 total 2835
--  OUTPUT: rank 4: order 9 total 2052
--  OUTPUT: rank 5: order 4 total 1980
--  OUTPUT: orders 12 grand total 18831

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: rank 1: order 11 total 3650
--  OUTPUT: rank 2: order 1 total 3050
--  OUTPUT: rank 3: order 6 total 2835
--  OUTPUT: rank 4: order 9 total 2052
--  OUTPUT: rank 5: order 4 total 1980
--  OUTPUT: orders 12 grand total 18831
