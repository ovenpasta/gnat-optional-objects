--  Review 8 corpus program (tools/review8/c/src/e32_orderbook.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Limit order book for one instrument. Each side is an optional list of
--  price levels (bids by decreasing price, asks by increasing price); each
--  level owns an optional FIFO queue of resting orders. Incoming limit and
--  market orders are matched against the opposite side (partial fills,
--  removal of filled orders and empty levels), the rest is queued at its
--  level; orders can be cancelled or have their quantity reduced; trades
--  are recorded in an optional log list and summarised per trader.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E32_Orderbook is

   type Side is (Buy, Sell);
   subtype Trader is Character range 'A' .. 'Z';

   type Order is record
      Id    : Positive;
      Who   : Trader;
      Qty   : Positive;
      Next  : null or Order;
   end record;
   subtype Queue is null or Order;

   type Level is record
      Price  : Positive;
      Orders : Queue;
      Total  : Natural := 0;
      Next   : null or Level;
   end record;
   subtype Book is null or Level;

   type Trade is record
      Buyer, Seller : Trader;
      Price, Qty    : Positive;
      Next          : null or Trade;
   end record;
   subtype Trade_Log is null or Trade;

   Bids, Asks : Book;
   Log        : Trade_Log;
   Next_Id    : Positive := 1;
   N_Trades   : Natural := 0;

   procedure Append_Order (Q : in out Queue; O : Order) is
   begin
      if Q = null then
         Q := O;
      else
         Append_Order (Q.Next, O);
      end if;
   end Append_Order;

   procedure Record_Trade (Buyer, Seller : Trader; Price, Qty : Positive) is
   begin
      Log := Trade'(Buyer, Seller, Price, Qty, Log);
      N_Trades := N_Trades + 1;
      Put_Line ("  trade: " & Buyer & " buys" & Qty'Image & " from " & Seller
                & " @" & Price'Image);
   end Record_Trade;

   function Better (S : Side; A, B : Positive) return Boolean is
     (if S = Buy then A > B else A < B);

   function Crosses (S : Side; Limit, Level_Price : Positive) return Boolean
   is (if S = Buy then Level_Price <= Limit else Level_Price >= Limit);

   procedure Rest (B : in out Book; S : Side; Price : Positive; O : Order) is
   begin
      if B = null or else Better (S, Price, B.Price) then
         B := Level'(Price => Price, Orders => O, Total => O.Qty, Next => B);
      elsif B.Price = Price then
         Append_Order (B.Orders, O);
         B.Total := B.Total + O.Qty;
      else
         Rest (B.Next, S, Price, O);
      end if;
   end Rest;

   --  Match an incoming order of side S (Limit = 0 for market orders)
   --  against the opposite book; Qty is reduced by what was filled.
   procedure Match (Opp : in out Book; S : Side; Who : Trader;
                    Limit : Natural; Qty : in out Natural) is
   begin
      while Qty > 0 and then Opp /= null
        and then (Limit = 0 or else Crosses (S, Limit, Opp.Price))
      loop
         declare
            Fill : constant Positive := Natural'Min (Qty, Opp.Orders.Qty);
         begin
            if S = Buy then
               Record_Trade (Who, Opp.Orders.Who, Opp.Price, Fill);
            else
               Record_Trade (Opp.Orders.Who, Who, Opp.Price, Fill);
            end if;
            Qty := Qty - Fill;
            Opp.Total := Opp.Total - Fill;
            if Fill = Opp.Orders.Qty then
               Opp.Orders := Opp.Orders.Next;
               if Opp.Orders = null then
                  Opp := Opp.Next;
               end if;
            else
               Opp.Orders.Qty := Opp.Orders.Qty - Fill;
            end if;
         end;
      end loop;
   end Match;

   procedure Submit (S : Side; Who : Trader; Price : Natural; Qty : Positive)
   is
      Left : Natural := Qty;
      Id   : constant Positive := Next_Id;
   begin
      Next_Id := Next_Id + 1;
      Put_Line ("order" & Id'Image & ": " & Who & " " & S'Image & Qty'Image
                & (if Price = 0 then " at market" else " @" & Price'Image));
      if S = Buy then
         Match (Asks, S, Who, Price, Left);
      else
         Match (Bids, S, Who, Price, Left);
      end if;
      if Left > 0 then
         if Price = 0 then
            Put_Line ("  unfilled market remainder" & Left'Image
                      & " dropped");
         elsif S = Buy then
            Rest (Bids, S, Price, Order'(Id, Who, Left, null));
         else
            Rest (Asks, S, Price, Order'(Id, Who, Left, null));
         end if;
      end if;
   end Submit;

   procedure Remove_From_Queue (Q : in out Queue; Id : Positive;
                                Reduce : Natural; Removed : out Natural) is
   begin
      if Q = null then
         Removed := 0;
      elsif Q.Id = Id then
         if Reduce = 0 or else Reduce >= Q.Qty then
            Removed := Q.Qty;
            Q := Q.Next;
         else
            Removed := Reduce;
            Q.Qty := Q.Qty - Reduce;
         end if;
      else
         Remove_From_Queue (Q.Next, Id, Reduce, Removed);
      end if;
   end Remove_From_Queue;

   procedure Cancel_In (B : in out Book; Id : Positive; Reduce : Natural;
                        Done : out Boolean) is
      Removed : Natural;
   begin
      if B = null then
         Done := False;
         return;
      end if;
      Remove_From_Queue (B.Orders, Id, Reduce, Removed);
      if Removed > 0 then
         B.Total := B.Total - Removed;
         if B.Orders = null then
            B := B.Next;
         end if;
         Done := True;
      else
         Cancel_In (B.Next, Id, Reduce, Done);
      end if;
   end Cancel_In;

   procedure Cancel (Id : Positive; Reduce : Natural := 0) is
      Done : Boolean;
   begin
      Cancel_In (Bids, Id, Reduce, Done);
      if not Done then
         Cancel_In (Asks, Id, Reduce, Done);
      end if;
      Put_Line ((if Reduce = 0 then "cancel" else "reduce") & Id'Image
                & ": " & (if Done then "ok" else "not found"));
   end Cancel;

   procedure Show_Side (Title : String; B : Book) is
      L : Book := B;
   begin
      Put (Title);
      while L /= null loop
         Put (L.Price'Image & "x" & L.Total'Image (2 .. L.Total'Image'Last)
              & "[");
         declare
            O : Queue := L.Orders;
         begin
            while O /= null loop
               Put (O.Who & O.Qty'Image (2 .. O.Qty'Image'Last));
               O := O.Next;
               if O /= null then
                  Put (",");
               end if;
            end loop;
         end;
         Put ("]");
         L := L.Next;
      end loop;
      New_Line;
   end Show_Side;

   procedure Show is
   begin
      Show_Side ("  bids:", Bids);
      Show_Side ("  asks:", Asks);
      if Bids /= null and then Asks /= null then
         Put_Line ("  spread:" & Integer'Image (Asks.Price - Bids.Price));
      end if;
   end Show;

   type Position is record
      Bought, Sold : Natural := 0;
      Cash         : Integer := 0;
   end record;
   Positions : array (Trader) of Position;

   procedure Settle (L : Trade_Log) is
   begin
      if L /= null then
         Settle (L.Next);
         Positions (L.Buyer).Bought := Positions (L.Buyer).Bought + L.Qty;
         Positions (L.Buyer).Cash := Positions (L.Buyer).Cash - L.Qty * L.Price;
         Positions (L.Seller).Sold := Positions (L.Seller).Sold + L.Qty;
         Positions (L.Seller).Cash :=
           Positions (L.Seller).Cash + L.Qty * L.Price;
      end if;
   end Settle;

   function Volume (L : Trade_Log) return Natural is
     (if L = null then 0 else L.Qty + Volume (L.Next));

begin
   Submit (Sell, 'A', 101, 10);
   Submit (Sell, 'B', 103, 5);
   Submit (Sell, 'C', 101, 7);
   Submit (Buy, 'D', 99, 8);
   Submit (Buy, 'E', 100, 4);
   Submit (Buy, 'F', 99, 6);
   Show;
   Submit (Buy, 'G', 102, 12);
   Show;
   Submit (Sell, 'H', 99, 15);
   Show;
   Cancel (6, Reduce => 2);
   Cancel (2);
   Cancel (42);
   Show;
   Submit (Buy, 'I', 0, 20);
   Show;
   Submit (Sell, 'J', 0, 3);
   Submit (Buy, 'K', 105, 4);
   Submit (Buy, 'L', 104, 4);
   Submit (Sell, 'M', 104, 6);
   Show;

   declare
      Saved_Bids : constant Book := Bids;
   begin
      Submit (Sell, 'N', 1, 100);
      Show;
      Put_Line ("saved bids still there: "
                & Boolean'Image (Saved_Bids /= null and then Bids = null));
      Bids := Saved_Bids;
      Show;
   end;

   Settle (Log);
   Put_Line ("trades:" & N_Trades'Image & ", volume" & Volume (Log)'Image);
   for T in Trader loop
      if Positions (T).Bought + Positions (T).Sold > 0 then
         Put_Line ("  " & T & ": bought" & Positions (T).Bought'Image
                   & " sold" & Positions (T).Sold'Image & " cash"
                   & Positions (T).Cash'Image);
      end if;
   end loop;
   Log := null;
   Bids := null;
   Asks := null;
end Opt_Corpus3_E32_Orderbook;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: order 1: A SELL 10 @ 101
--  OUTPUT: order 2: B SELL 5 @ 103
--  OUTPUT: order 3: C SELL 7 @ 101
--  OUTPUT: order 4: D BUY 8 @ 99
--  OUTPUT: order 5: E BUY 4 @ 100
--  OUTPUT: order 6: F BUY 6 @ 99
--  OUTPUT:   bids: 100x4[E4] 99x14[D8,F6]
--  OUTPUT:   asks: 101x17[A10,C7] 103x5[B5]
--  OUTPUT:   spread: 1
--  OUTPUT: order 7: G BUY 12 @ 102
--  OUTPUT:   trade: G buys 10 from A @ 101
--  OUTPUT:   trade: G buys 2 from C @ 101
--  OUTPUT:   bids: 100x4[E4] 99x14[D8,F6]
--  OUTPUT:   asks: 101x5[C5] 103x5[B5]
--  OUTPUT:   spread: 1
--  OUTPUT: order 8: H SELL 15 @ 99
--  OUTPUT:   trade: E buys 4 from H @ 100
--  OUTPUT:   trade: D buys 8 from H @ 99
--  OUTPUT:   trade: F buys 3 from H @ 99
--  OUTPUT:   bids: 99x3[F3]
--  OUTPUT:   asks: 101x5[C5] 103x5[B5]
--  OUTPUT:   spread: 2
--  OUTPUT: reduce 6: ok
--  OUTPUT: cancel 2: ok
--  OUTPUT: cancel 42: not found
--  OUTPUT:   bids: 99x1[F1]
--  OUTPUT:   asks: 101x5[C5]
--  OUTPUT:   spread: 2
--  OUTPUT: order 9: I BUY 20 at market
--  OUTPUT:   trade: I buys 5 from C @ 101
--  OUTPUT:   unfilled market remainder 15 dropped
--  OUTPUT:   bids: 99x1[F1]
--  OUTPUT:   asks:
--  OUTPUT: order 10: J SELL 3 at market
--  OUTPUT:   trade: F buys 1 from J @ 99
--  OUTPUT:   unfilled market remainder 2 dropped
--  OUTPUT: order 11: K BUY 4 @ 105
--  OUTPUT: order 12: L BUY 4 @ 104
--  OUTPUT: order 13: M SELL 6 @ 104
--  OUTPUT:   trade: K buys 4 from M @ 105
--  OUTPUT:   trade: L buys 2 from M @ 104
--  OUTPUT:   bids: 104x2[L2]
--  OUTPUT:   asks:
--  OUTPUT: order 14: N SELL 100 @ 1
--  OUTPUT:   trade: L buys 2 from N @ 104
--  OUTPUT:   bids:
--  OUTPUT:   asks: 1x98[N98]
--  OUTPUT: saved bids still there: TRUE
--  OUTPUT:   bids: 104x2[L2]
--  OUTPUT:   asks: 1x98[N98]
--  OUTPUT:   spread:-103
--  OUTPUT: trades: 10, volume 41
--  OUTPUT:   A: bought 0 sold 10 cash 1010
--  OUTPUT:   C: bought 0 sold 7 cash 707
--  OUTPUT:   D: bought 8 sold 0 cash-792
--  OUTPUT:   E: bought 4 sold 0 cash-400
--  OUTPUT:   F: bought 4 sold 0 cash-396
--  OUTPUT:   G: bought 12 sold 0 cash-1212
--  OUTPUT:   H: bought 0 sold 15 cash 1489
--  OUTPUT:   I: bought 5 sold 0 cash-505
--  OUTPUT:   J: bought 0 sold 1 cash 99
--  OUTPUT:   K: bought 4 sold 0 cash-420
--  OUTPUT:   L: bought 4 sold 0 cash-416
--  OUTPUT:   M: bought 0 sold 6 cash 628
--  OUTPUT:   N: bought 0 sold 2 cash 208

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: order 1: A SELL 10 @ 101
--  OUTPUT: order 2: B SELL 5 @ 103
--  OUTPUT: order 3: C SELL 7 @ 101
--  OUTPUT: order 4: D BUY 8 @ 99
--  OUTPUT: order 5: E BUY 4 @ 100
--  OUTPUT: order 6: F BUY 6 @ 99
--  OUTPUT:   bids: 100x4[E4] 99x14[D8,F6]
--  OUTPUT:   asks: 101x17[A10,C7] 103x5[B5]
--  OUTPUT:   spread: 1
--  OUTPUT: order 7: G BUY 12 @ 102
--  OUTPUT:   trade: G buys 10 from A @ 101
--  OUTPUT:   trade: G buys 2 from C @ 101
--  OUTPUT:   bids: 100x4[E4] 99x14[D8,F6]
--  OUTPUT:   asks: 101x5[C5] 103x5[B5]
--  OUTPUT:   spread: 1
--  OUTPUT: order 8: H SELL 15 @ 99
--  OUTPUT:   trade: E buys 4 from H @ 100
--  OUTPUT:   trade: D buys 8 from H @ 99
--  OUTPUT:   trade: F buys 3 from H @ 99
--  OUTPUT:   bids: 99x3[F3]
--  OUTPUT:   asks: 101x5[C5] 103x5[B5]
--  OUTPUT:   spread: 2
--  OUTPUT: reduce 6: ok
--  OUTPUT: cancel 2: ok
--  OUTPUT: cancel 42: not found
--  OUTPUT:   bids: 99x1[F1]
--  OUTPUT:   asks: 101x5[C5]
--  OUTPUT:   spread: 2
--  OUTPUT: order 9: I BUY 20 at market
--  OUTPUT:   trade: I buys 5 from C @ 101
--  OUTPUT:   unfilled market remainder 15 dropped
--  OUTPUT:   bids: 99x1[F1]
--  OUTPUT:   asks:
--  OUTPUT: order 10: J SELL 3 at market
--  OUTPUT:   trade: F buys 1 from J @ 99
--  OUTPUT:   unfilled market remainder 2 dropped
--  OUTPUT: order 11: K BUY 4 @ 105
--  OUTPUT: order 12: L BUY 4 @ 104
--  OUTPUT: order 13: M SELL 6 @ 104
--  OUTPUT:   trade: K buys 4 from M @ 105
--  OUTPUT:   trade: L buys 2 from M @ 104
--  OUTPUT:   bids: 104x2[L2]
--  OUTPUT:   asks:
--  OUTPUT: order 14: N SELL 100 @ 1
--  OUTPUT:   trade: L buys 2 from N @ 104
--  OUTPUT:   bids:
--  OUTPUT:   asks: 1x98[N98]
--  OUTPUT: saved bids still there: TRUE
--  OUTPUT:   bids: 104x2[L2]
--  OUTPUT:   asks: 1x98[N98]
--  OUTPUT:   spread:-103
--  OUTPUT: trades: 10, volume 41
--  OUTPUT:   A: bought 0 sold 10 cash 1010
--  OUTPUT:   C: bought 0 sold 7 cash 707
--  OUTPUT:   D: bought 8 sold 0 cash-792
--  OUTPUT:   E: bought 4 sold 0 cash-400
--  OUTPUT:   F: bought 4 sold 0 cash-396
--  OUTPUT:   G: bought 12 sold 0 cash-1212
--  OUTPUT:   H: bought 0 sold 15 cash 1489
--  OUTPUT:   I: bought 5 sold 0 cash-505
--  OUTPUT:   J: bought 0 sold 1 cash 99
--  OUTPUT:   K: bought 4 sold 0 cash-420
--  OUTPUT:   L: bought 4 sold 0 cash-416
--  OUTPUT:   M: bought 0 sold 6 cash 628
--  OUTPUT:   N: bought 0 sold 2 cash 208
