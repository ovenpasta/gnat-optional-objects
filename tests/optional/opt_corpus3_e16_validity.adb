--  Review 8 corpus program (tools/review8/c/src/e16_validity.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  SWITCHES: -gnatVa
--  Ordinary program built with all validity checks: enumerations and
--  constrained ranges inside records with optional parts, in out and
--  out parameters of such types, arrays of optional records, a work
--  order system with a state machine per order and an optional list of
--  line items, plus aggregates and slices.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E16_Validity is

   type Status is (Draft, Submitted, Approved, Shipped, Closed, Cancelled);
   subtype Qty is Integer range 1 .. 500;
   subtype Price is Natural range 0 .. 100_000;   --  cents
   type Priority is range 1 .. 5;

   type Line is record
      Sku   : String (1 .. 5);
      Count : Qty;
      Unit  : Price;
      Next  : null or Line;
   end record;

   subtype Lines is null or Line;

   type Address is record
      Zone  : Character range 'A' .. 'F';
      Floor : Integer range -2 .. 40;
   end record;

   type Order is record
      Id      : Positive;
      State   : Status := Draft;
      Prio    : Priority := 3;
      Items   : Lines;
      Ship_To : null or Address;
   end record;

   type Slot is range 1 .. 8;
   type Order_Table is array (Slot) of null or Order;

   Orders : Order_Table;

   function Total (L : Lines) return Natural is
     (if L = null then 0 else L.Count * L.Unit + Total (L.Next));

   function Item_Count (L : Lines) return Natural is
     (if L = null then 0 else L.Count + Item_Count (L.Next));

   procedure Add_Line (O : in out Order; Sku : String; C : Qty; U : Price) is
      procedure Add (L : in out Lines) is
      begin
         if L = null then
            L := Line'(Sku => Sku, Count => C, Unit => U, Next => null);
         elsif L.Sku = Sku then
            L.Count := Qty'Min (Qty'Last, L.Count + C);
         else
            Add (L.Next);
         end if;
      end Add;
   begin
      Add (O.Items);
   end Add_Line;

   procedure Drop_Line (L : in out Lines; Sku : String; Found : out Boolean) is
   begin
      if L = null then
         Found := False;
      elsif L.Sku = Sku then
         L := L.Next;
         Found := True;
      else
         Drop_Line (L.Next, Sku, Found);
      end if;
   end Drop_Line;

   procedure Advance (O : in out Order; Ok : out Boolean) is
   begin
      Ok := True;
      case O.State is
         when Draft =>
            if O.Items = null then
               Ok := False;
            else
               O.State := Submitted;
            end if;
         when Submitted =>
            O.State := Approved;
         when Approved =>
            if O.Ship_To = null then
               Ok := False;
            else
               O.State := Shipped;
            end if;
         when Shipped =>
            O.State := Closed;
         when Closed | Cancelled =>
            Ok := False;
      end case;
   end Advance;

   procedure Find_Free (T : Order_Table; S : out Slot; Found : out Boolean) is
   begin
      Found := False;
      S := Slot'First;
      for I in T'Range loop
         if T (I) = null then
            S := I;
            Found := True;
            return;
         end if;
      end loop;
   end Find_Free;

   Next_Id : Positive := 100;

   function New_Order (P : Priority) return Slot is
      S     : Slot;
      Found : Boolean;
   begin
      Find_Free (Orders, S, Found);
      if not Found then
         raise Storage_Error with "order table full";
      end if;
      Next_Id := Next_Id + 1;
      Orders (S) := Order'(Id => Next_Id, State => Draft, Prio => P,
                           Items => null, Ship_To => null);
      return S;
   end New_Order;

   procedure Report is
   begin
      for I in Orders'Range loop
         if Orders (I) /= null then
            Put_Line ("  slot" & I'Image & " order" & Orders (I).Id'Image
                      & " " & Orders (I).State'Image & " prio" & Orders (I).Prio'Image
                      & " items" & Item_Count (Orders (I).Items)'Image
                      & " total" & Total (Orders (I).Items)'Image
                      & (if Orders (I).Ship_To = null then " no-address"
                         else " zone " & Orders (I).Ship_To.Zone
                              & " floor" & Orders (I).Ship_To.Floor'Image));
         end if;
      end loop;
   end Report;

   A, B, C : Slot;
   Ok      : Boolean;
   Found   : Boolean;
begin
   A := New_Order (2);
   B := New_Order (5);
   C := New_Order (1);
   Add_Line (Orders (A), "BOLTS", 100, 12);
   Add_Line (Orders (A), "NUTS ", 100, 8);
   Add_Line (Orders (A), "BOLTS", 450, 12);     --  capped at Qty'Last
   Add_Line (Orders (B), "PIPE ", 3, 2_500);
   Orders (A).Ship_To := Address'(Zone => 'C', Floor => -1);
   Report;

   for Round in 1 .. 5 loop
      for S in Slot loop
         if Orders (S) /= null then
            Advance (Orders (S), Ok);
            if not Ok then
               Put_Line ("  round" & Round'Image & ": order" & Orders (S).Id'Image
                         & " blocked in " & Orders (S).State'Image);
            end if;
         end if;
      end loop;
      if Round = 2 then
         Orders (B).Ship_To := Address'('F', 12);
         Add_Line (Orders (C), "VALVE", 2, 9_999);
      end if;
   end loop;
   Report;

   Drop_Line (Orders (A).Items, "NUTS ", Found);
   Put_Line ("dropped NUTS: " & Found'Image);
   Drop_Line (Orders (A).Items, "GEARS", Found);
   Put_Line ("dropped GEARS: " & Found'Image);

   --  cancel and recycle a slot, copy an order into another slot
   Orders (B).State := Cancelled;
   Orders (B) := null;
   declare
      S : constant Slot := New_Order (4);
   begin
      Orders (S).Items := Orders (A).Items;
      Orders (S).Ship_To := Orders (C).Ship_To;
      Add_Line (Orders (S), "WASHR", 10, 1);
   end;

   --  reorder slots by priority (bubble sort on the optional elements)
   for Pass in 1 .. Orders'Length loop
      for I in Orders'First .. Slot'Pred (Orders'Last) loop
         if Orders (I + 1) /= null
           and then (Orders (I) = null or else Orders (I + 1).Prio < Orders (I).Prio)
         then
            declare
               Tmp : constant Order_Table := Orders;
            begin
               Orders (I) := Tmp (I + 1);
               Orders (I + 1) := Tmp (I);
            end;
         end if;
      end loop;
   end loop;
   Report;

   --  slices of the table
   declare
      Front : constant Order_Table := (1 .. 2 => Orders (1), 3 .. 8 => null);
      Kept  : Natural := 0;
   begin
      for O of Front loop
         if O /= null then
            Kept := Kept + 1;
         end if;
      end loop;
      Orders (5 .. 8) := Orders (1 .. 4);
      Put_Line ("front kept" & Kept'Image & " ; after slice copy:");
      Report;
   end;
end Opt_Corpus3_E16_Validity;

--  TEST: run -gnatX0 -gnatwJ -gnatVa
--  OUTPUT:   slot 1 order 101 DRAFT prio 2 items 600 total 6800 zone C floor-1
--  OUTPUT:   slot 2 order 102 DRAFT prio 5 items 3 total 7500 no-address
--  OUTPUT:   slot 3 order 103 DRAFT prio 1 items 0 total 0 no-address
--  OUTPUT:   round 1: order 103 blocked in DRAFT
--  OUTPUT:   round 2: order 103 blocked in DRAFT
--  OUTPUT:   round 5: order 101 blocked in CLOSED
--  OUTPUT:   round 5: order 102 blocked in CLOSED
--  OUTPUT:   round 5: order 103 blocked in APPROVED
--  OUTPUT:   slot 1 order 101 CLOSED prio 2 items 600 total 6800 zone C floor-1
--  OUTPUT:   slot 2 order 102 CLOSED prio 5 items 3 total 7500 zone F floor 12
--  OUTPUT:   slot 3 order 103 APPROVED prio 1 items 2 total 19998 no-address
--  OUTPUT: dropped NUTS: TRUE
--  OUTPUT: dropped GEARS: FALSE
--  OUTPUT:   slot 1 order 103 APPROVED prio 1 items 2 total 19998 no-address
--  OUTPUT:   slot 2 order 101 CLOSED prio 2 items 500 total 6000 zone C floor-1
--  OUTPUT:   slot 3 order 104 DRAFT prio 4 items 510 total 6010 no-address
--  OUTPUT: front kept 2 ; after slice copy:
--  OUTPUT:   slot 1 order 103 APPROVED prio 1 items 2 total 19998 no-address
--  OUTPUT:   slot 2 order 101 CLOSED prio 2 items 500 total 6000 zone C floor-1
--  OUTPUT:   slot 3 order 104 DRAFT prio 4 items 510 total 6010 no-address
--  OUTPUT:   slot 5 order 103 APPROVED prio 1 items 2 total 19998 no-address
--  OUTPUT:   slot 6 order 101 CLOSED prio 2 items 500 total 6000 zone C floor-1
--  OUTPUT:   slot 7 order 104 DRAFT prio 4 items 510 total 6010 no-address

--  TEST: run -gnatX0 -gnatwJ -gnatVa -gnata
--  OUTPUT:   slot 1 order 101 DRAFT prio 2 items 600 total 6800 zone C floor-1
--  OUTPUT:   slot 2 order 102 DRAFT prio 5 items 3 total 7500 no-address
--  OUTPUT:   slot 3 order 103 DRAFT prio 1 items 0 total 0 no-address
--  OUTPUT:   round 1: order 103 blocked in DRAFT
--  OUTPUT:   round 2: order 103 blocked in DRAFT
--  OUTPUT:   round 5: order 101 blocked in CLOSED
--  OUTPUT:   round 5: order 102 blocked in CLOSED
--  OUTPUT:   round 5: order 103 blocked in APPROVED
--  OUTPUT:   slot 1 order 101 CLOSED prio 2 items 600 total 6800 zone C floor-1
--  OUTPUT:   slot 2 order 102 CLOSED prio 5 items 3 total 7500 zone F floor 12
--  OUTPUT:   slot 3 order 103 APPROVED prio 1 items 2 total 19998 no-address
--  OUTPUT: dropped NUTS: TRUE
--  OUTPUT: dropped GEARS: FALSE
--  OUTPUT:   slot 1 order 103 APPROVED prio 1 items 2 total 19998 no-address
--  OUTPUT:   slot 2 order 101 CLOSED prio 2 items 500 total 6000 zone C floor-1
--  OUTPUT:   slot 3 order 104 DRAFT prio 4 items 510 total 6010 no-address
--  OUTPUT: front kept 2 ; after slice copy:
--  OUTPUT:   slot 1 order 103 APPROVED prio 1 items 2 total 19998 no-address
--  OUTPUT:   slot 2 order 101 CLOSED prio 2 items 500 total 6000 zone C floor-1
--  OUTPUT:   slot 3 order 104 DRAFT prio 4 items 510 total 6010 no-address
--  OUTPUT:   slot 5 order 103 APPROVED prio 1 items 2 total 19998 no-address
--  OUTPUT:   slot 6 order 101 CLOSED prio 2 items 500 total 6000 zone C floor-1
--  OUTPUT:   slot 7 order 104 DRAFT prio 4 items 510 total 6010 no-address
