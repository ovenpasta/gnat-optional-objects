--  Review 8 corpus program (tools/review8/c/src/e11_tasksim.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Order-processing simulation with tasks. A dispatcher task produces
--  orders (records with an optional list of lines and an optional
--  shipping record). Orders go through a protected bounded queue (entry
--  Put / entry Get, records copied in and out) to a pool of picker tasks.
--  Each picker prices the lines, sorts them (in an optional list, by
--  insertion into a local tree and flattening), attaches an optional
--  invoice and hands the order to a protected store (protected procedure
--  with an in out record update, function returning a copy). A rendezvous
--  with an auditor task checks totals. The main task prints everything in
--  order id order, so the output does not depend on scheduling.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E11_Tasksim is

   type Line is record
      Sku   : Positive;
      Qty   : Positive;
      Price : Natural := 0;
      Next  : null or Line;
   end record;
   subtype Lines is null or Line;

   type Shipping is record
      Zone   : Character;
      Weight : Natural;
   end record;

   type Invoice is record
      Subtotal : Natural;
      Shipping : Natural;
      Total    : Natural;
      Picker   : Positive;
   end record;

   type Order is record
      Id      : Natural := 0;
      Items   : Lines;
      Ship    : null or Shipping;
      Bill    : null or Invoice;
      Audited : Boolean := False;
   end record;

   Num_Orders  : constant := 30;
   Num_Pickers : constant := 3;

   type Order_Ring is array (1 .. 5) of Order;

   protected Queue is
      entry Put (O : Order);
      entry Get (O : out Order; Finished : out Boolean);
      procedure Close;
   private
      Ring   : Order_Ring;
      Head   : Positive := 1;
      Count  : Natural := 0;
      Closed : Boolean := False;
   end Queue;

   protected body Queue is
      entry Put (O : Order) when Count < Ring'Length is
         Tail : constant Positive := (Head + Count - 1) mod Ring'Length + 1;
      begin
         Ring (Tail) := O;
         Count := Count + 1;
      end Put;

      entry Get (O : out Order; Finished : out Boolean)
        when Count > 0 or else Closed
      is
      begin
         if Count = 0 then
            Finished := True;
            O := (others => <>);
         else
            Finished := False;
            O := Ring (Head);
            Ring (Head) := (others => <>);
            Head := Head mod Ring'Length + 1;
            Count := Count - 1;
         end if;
      end Get;

      procedure Close is
      begin
         Closed := True;
      end Close;
   end Queue;

   type Order_Table is array (1 .. Num_Orders) of Order;
   type Count_Array is array (1 .. Num_Pickers) of Natural;

   --  (Fix was first declared inside the protected body: rejected in both
   --  modes, see repro/e11_prot_internal_call.adb)
   procedure Fix (B : in out Invoice; Discount : Natural) is
   begin
      B.Total := B.Total - Natural'Min (Discount, B.Total);
   end Fix;

   protected Store is
      procedure Deposit (O : Order);
      procedure Mark_Audited (Id : Positive; Ok : Boolean);
      procedure Adjust (Id : Positive; Discount : Natural);
      function Get (Id : Positive) return Order;
      function Done return Natural;
      entry Wait_All;
   private
      Table   : Order_Table;
      N_Done  : Natural := 0;
   end Store;

   protected body Store is
      procedure Deposit (O : Order) is
      begin
         Table (O.Id) := O;
         N_Done := N_Done + 1;
      end Deposit;

      procedure Mark_Audited (Id : Positive; Ok : Boolean) is
      begin
         Table (Id).Audited := Ok;
      end Mark_Audited;

      procedure Adjust (Id : Positive; Discount : Natural) is
      begin
         if Table (Id).Bill /= null then
            Fix (Table (Id).Bill, Discount);
         end if;
      end Adjust;

      function Get (Id : Positive) return Order is (Table (Id));

      function Done return Natural is (N_Done);

      entry Wait_All when N_Done = Num_Orders is
      begin
         null;
      end Wait_All;
   end Store;

   --  pure helpers used by the tasks (no shared state)

   function Unit_Price (Sku : Positive) return Natural is
     ((Sku * 37) mod 50 + 5);

   procedure Price_Lines (L : in out Lines) is
   begin
      if L /= null then
         L.Price := Unit_Price (L.Sku) * L.Qty;
         Price_Lines (L.Next);
      end if;
   end Price_Lines;

   type Sort_Node is record
      Item        : Line;
      Left, Right : null or Sort_Node;
   end record;
   subtype Sort_Tree is null or Sort_Node;

   procedure Insert (T : in out Sort_Tree; L : Line) is
   begin
      if T = null then
         T := Sort_Node'(Item => L, Left => null, Right => null);
         T.Item.Next := null;
      elsif L.Sku < T.Item.Sku then
         Insert (T.Left, L);
      else
         Insert (T.Right, L);
      end if;
   end Insert;

   procedure Flatten (T : Sort_Tree; Into : in out Lines) is
   begin
      --  reverse in-order traversal, pushing in front
      if T /= null then
         Flatten (T.Right, Into);
         Into := Line'(Sku => T.Item.Sku, Qty => T.Item.Qty,
                       Price => T.Item.Price, Next => Into);
         Flatten (T.Left, Into);
      end if;
   end Flatten;

   procedure Sort_Lines (L : in out Lines) is
      T   : Sort_Tree;
      Cur : Lines := L;
   begin
      while Cur /= null loop
         Insert (T, Cur);
         Cur := Cur.Next;
      end loop;
      L := null;
      Flatten (T, L);
   end Sort_Lines;

   function Subtotal (L : Lines) return Natural is
     (if L = null then 0 else L.Price + Subtotal (L.Next));

   function Line_Count (L : Lines) return Natural is
     (if L = null then 0 else 1 + Line_Count (L.Next));

   function Weight (L : Lines) return Natural is
     (if L = null then 0 else L.Qty * (L.Sku mod 4 + 1) + Weight (L.Next));

   function Make_Order (Id : Positive) return Order is
      O : Order;
   begin
      O.Id := Id;
      for K in 1 .. Id mod 5 + 1 loop
         O.Items := Line'(Sku => (Id * 7 + K * 13) mod 40 + 1,
                          Qty => K, Price => 0, Next => O.Items);
      end loop;
      if Id mod 3 /= 0 then
         O.Ship := Shipping'(Zone => Character'Val (Character'Pos ('A') +
                                                    Id mod 4),
                             Weight => 0);
      end if;
      return O;
   end Make_Order;

   task Dispatcher;
   task body Dispatcher is
   begin
      for Id in 1 .. Num_Orders loop
         Queue.Put (Make_Order (Id));
      end loop;
      Queue.Close;
   end Dispatcher;

   task type Picker (Me : Positive);

   task body Picker is
      O    : Order;
      Fin  : Boolean;
      Ship : Natural;
   begin
      loop
         Queue.Get (O, Fin);
         exit when Fin;
         Price_Lines (O.Items);
         Sort_Lines (O.Items);
         if O.Ship /= null then
            O.Ship.Weight := Weight (O.Items);
            Ship := (case O.Ship.Zone is
                       when 'A' => 5,
                       when 'B' => 8,
                       when others => 12) + O.Ship.Weight / 10;
         else
            Ship := 0;
         end if;
         O.Bill := Invoice'(Subtotal => Subtotal (O.Items),
                            Shipping => Ship,
                            Total    => Subtotal (O.Items) + Ship,
                            Picker   => Me);
         Store.Deposit (O);
      end loop;
   end Picker;

   task Auditor is
      entry Check (O : Order; Ok : out Boolean);
      entry Stop;
   end Auditor;

   task body Auditor is
      Checked : Natural := 0;
   begin
      loop
         select
            accept Check (O : Order; Ok : out Boolean) do
               Ok := O.Bill /= null
                 and then O.Bill.Subtotal = Subtotal (O.Items)
                 and then O.Bill.Total = O.Bill.Subtotal + O.Bill.Shipping;
               Checked := Checked + 1;
            end Check;
         or
            accept Stop;
            exit;
         end select;
      end loop;
   end Auditor;

   P1 : Picker (1);
   P2 : Picker (2);
   P3 : Picker (3);

   Grand    : Natural := 0;
   Shipped  : Natural := 0;
begin
   Store.Wait_All;
   Put_Line ("done:" & Store.Done'Image);

   for Id in 1 .. Num_Orders loop
      declare
         Ok : Boolean;
      begin
         Auditor.Check (Store.Get (Id), Ok);
         Store.Mark_Audited (Id, Ok);
      end;
      if Id mod 7 = 0 then
         Store.Adjust (Id, 10);
      end if;
   end loop;
   Auditor.Stop;

   for Id in 1 .. Num_Orders loop
      declare
         O   : constant Order := Store.Get (Id);
         Cur : Lines := O.Items;
      begin
         Put ("order" & O.Id'Image & ":");
         while Cur /= null loop
            Put (" " & Cur.Sku'Image & "x" & Cur.Qty'Image & "=" &
                 Cur.Price'Image);
            Cur := Cur.Next;
         end loop;
         if O.Ship /= null then
            Put (" ship " & O.Ship.Zone & O.Ship.Weight'Image);
            Shipped := Shipped + 1;
         end if;
         Put_Line (" total" & O.Bill.Total'Image & " lines" &
                   Line_Count (O.Items)'Image &
                   (if O.Audited then " audited" else " FAILED"));
         Grand := Grand + O.Bill.Total;
      end;
   end loop;
   Put_Line ("grand total" & Grand'Image & " shipped" & Shipped'Image);
end Opt_Corpus3_E11_Tasksim;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: done: 30
--  OUTPUT: order 1:  21x 1= 32  34x 2= 26 ship B 8 total 66 lines 2 audited
--  OUTPUT: order 2:  1x 2= 84  14x 3= 69  28x 1= 41 ship C 14 total 207 lines 3 audited
--  OUTPUT: order 3:  8x 2= 102  21x 3= 96  34x 4= 52  35x 1= 50 total 300 lines 4 audited
--  OUTPUT: order 4:  1x 4= 168  2x 1= 29  14x 5= 115  15x 2= 20  28x 3= 123 ship A 37 total 463 lines 5 audited
--  OUTPUT: order 5:  9x 1= 38 ship B 2 total 46 lines 1 audited
--  OUTPUT: order 6:  16x 1= 47  29x 2= 56 total 103 lines 2 audited
--  OUTPUT: order 7:  9x 3= 114  23x 1= 6  36x 2= 74 ship D 12 total 197 lines 3 audited
--  OUTPUT: order 8:  3x 2= 32  16x 3= 141  29x 4= 112  30x 1= 15 ship A 22 total 307 lines 4 audited
--  OUTPUT: order 9:  9x 5= 190  10x 2= 50  23x 3= 18  36x 4= 148  37x 1= 24 total 430 lines 5 audited
--  OUTPUT: order 10:  4x 1= 53 ship C 1 total 65 lines 1 audited
--  OUTPUT: order 11:  11x 1= 12  24x 2= 86 ship D 6 total 110 lines 2 audited
--  OUTPUT: order 12:  4x 3= 159  18x 1= 21  31x 2= 104 total 284 lines 3 audited
--  OUTPUT: order 13:  11x 3= 36  24x 4= 172  25x 1= 30  38x 2= 22 ship B 24 total 270 lines 4 audited
--  OUTPUT: order 14:  4x 5= 265  5x 2= 80  18x 3= 63  31x 4= 208  32x 1= 39 ship C 35 total 660 lines 5 audited
--  OUTPUT: order 15:  39x 1= 48 total 48 lines 1 audited
--  OUTPUT: order 16:  6x 1= 27  19x 2= 16 ship A 11 total 49 lines 2 audited
--  OUTPUT: order 17:  13x 1= 36  26x 2= 34  39x 3= 144 ship B 20 total 224 lines 3 audited
--  OUTPUT: order 18:  6x 3= 81  19x 4= 32  20x 1= 45  33x 2= 52 total 210 lines 4 audited
--  OUTPUT: order 19:  13x 3= 108  26x 4= 68  27x 1= 54  39x 5= 240  40x 2= 70 ship D 44 total 556 lines 5 audited
--  OUTPUT: order 20:  34x 1= 13 ship A 3 total 18 lines 1 audited
--  OUTPUT: order 21:  1x 1= 42  14x 2= 46 total 78 lines 2 audited
--  OUTPUT: order 22:  8x 1= 51  21x 2= 64  34x 3= 39 ship C 14 total 167 lines 3 audited
--  OUTPUT: order 23:  1x 3= 126  14x 4= 92  15x 1= 10  28x 2= 82 ship D 24 total 324 lines 4 audited
--  OUTPUT: order 24:  8x 3= 153  21x 4= 128  22x 1= 19  34x 5= 65  35x 2= 100 total 465 lines 5 audited
--  OUTPUT: order 25:  29x 1= 28 ship B 2 total 36 lines 1 audited
--  OUTPUT: order 26:  9x 2= 76  36x 1= 37 ship C 5 total 125 lines 2 audited
--  OUTPUT: order 27:  3x 1= 16  16x 2= 94  29x 3= 84 total 194 lines 3 audited
--  OUTPUT: order 28:  9x 4= 152  10x 1= 25  23x 2= 12  36x 3= 111 ship A 22 total 297 lines 4 audited
--  OUTPUT: order 29:  3x 3= 48  16x 4= 188  17x 1= 34  29x 5= 140  30x 2= 30 ship B 34 total 451 lines 5 audited
--  OUTPUT: order 30:  24x 1= 43 total 43 lines 1 audited
--  OUTPUT: grand total 6793 shipped 20

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: done: 30
--  OUTPUT: order 1:  21x 1= 32  34x 2= 26 ship B 8 total 66 lines 2 audited
--  OUTPUT: order 2:  1x 2= 84  14x 3= 69  28x 1= 41 ship C 14 total 207 lines 3 audited
--  OUTPUT: order 3:  8x 2= 102  21x 3= 96  34x 4= 52  35x 1= 50 total 300 lines 4 audited
--  OUTPUT: order 4:  1x 4= 168  2x 1= 29  14x 5= 115  15x 2= 20  28x 3= 123 ship A 37 total 463 lines 5 audited
--  OUTPUT: order 5:  9x 1= 38 ship B 2 total 46 lines 1 audited
--  OUTPUT: order 6:  16x 1= 47  29x 2= 56 total 103 lines 2 audited
--  OUTPUT: order 7:  9x 3= 114  23x 1= 6  36x 2= 74 ship D 12 total 197 lines 3 audited
--  OUTPUT: order 8:  3x 2= 32  16x 3= 141  29x 4= 112  30x 1= 15 ship A 22 total 307 lines 4 audited
--  OUTPUT: order 9:  9x 5= 190  10x 2= 50  23x 3= 18  36x 4= 148  37x 1= 24 total 430 lines 5 audited
--  OUTPUT: order 10:  4x 1= 53 ship C 1 total 65 lines 1 audited
--  OUTPUT: order 11:  11x 1= 12  24x 2= 86 ship D 6 total 110 lines 2 audited
--  OUTPUT: order 12:  4x 3= 159  18x 1= 21  31x 2= 104 total 284 lines 3 audited
--  OUTPUT: order 13:  11x 3= 36  24x 4= 172  25x 1= 30  38x 2= 22 ship B 24 total 270 lines 4 audited
--  OUTPUT: order 14:  4x 5= 265  5x 2= 80  18x 3= 63  31x 4= 208  32x 1= 39 ship C 35 total 660 lines 5 audited
--  OUTPUT: order 15:  39x 1= 48 total 48 lines 1 audited
--  OUTPUT: order 16:  6x 1= 27  19x 2= 16 ship A 11 total 49 lines 2 audited
--  OUTPUT: order 17:  13x 1= 36  26x 2= 34  39x 3= 144 ship B 20 total 224 lines 3 audited
--  OUTPUT: order 18:  6x 3= 81  19x 4= 32  20x 1= 45  33x 2= 52 total 210 lines 4 audited
--  OUTPUT: order 19:  13x 3= 108  26x 4= 68  27x 1= 54  39x 5= 240  40x 2= 70 ship D 44 total 556 lines 5 audited
--  OUTPUT: order 20:  34x 1= 13 ship A 3 total 18 lines 1 audited
--  OUTPUT: order 21:  1x 1= 42  14x 2= 46 total 78 lines 2 audited
--  OUTPUT: order 22:  8x 1= 51  21x 2= 64  34x 3= 39 ship C 14 total 167 lines 3 audited
--  OUTPUT: order 23:  1x 3= 126  14x 4= 92  15x 1= 10  28x 2= 82 ship D 24 total 324 lines 4 audited
--  OUTPUT: order 24:  8x 3= 153  21x 4= 128  22x 1= 19  34x 5= 65  35x 2= 100 total 465 lines 5 audited
--  OUTPUT: order 25:  29x 1= 28 ship B 2 total 36 lines 1 audited
--  OUTPUT: order 26:  9x 2= 76  36x 1= 37 ship C 5 total 125 lines 2 audited
--  OUTPUT: order 27:  3x 1= 16  16x 2= 94  29x 3= 84 total 194 lines 3 audited
--  OUTPUT: order 28:  9x 4= 152  10x 1= 25  23x 2= 12  36x 3= 111 ship A 22 total 297 lines 4 audited
--  OUTPUT: order 29:  3x 3= 48  16x 4= 188  17x 1= 34  29x 5= 140  30x 2= 30 ship B 34 total 451 lines 5 audited
--  OUTPUT: order 30:  24x 1= 43 total 43 lines 1 audited
--  OUTPUT: grand total 6793 shipped 20
