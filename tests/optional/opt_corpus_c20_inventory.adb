--  Non-interference corpus (review6/corpus/src/c20_inventory.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Inventory system with a global catalogue. Calls that take parts of the
--  catalogue by reference run user code that reads the catalogue, copies
--  it, writes other parts of the same block, releases/replaces blocks
--  BELOW or BESIDE the referenced part, or releases unrelated optionals.
--  None of this releases a block that is still referenced.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C20_Inventory is

   type Qty_Arr is array (1 .. 3) of Natural;

   type Item is record
      Code  : String (1 .. 4);
      Qty   : Qty_Arr := (others => 0);
      Price : Natural := 0;
      Next  : null or Item;
   end record;

   type Catalogue is record
      Items   : null or Item;
      Backup  : null or Item;
      Version : Natural := 0;
   end record;

   G       : null or Catalogue;
   Scratch : null or Item;
   Audit   : Natural := 0;

   function Count (L : null or Item) return Natural is
     (if L = null then 0 else 1 + Count (L.Next));

   --  (as an expression function this hangs gnat1: repro/r03)
   function Total_Qty (L : null or Item) return Natural is
   begin
      return (if L = null then 0
              else L.Qty'Reduce ("+", 0) + Total_Qty (L.Next));
   end Total_Qty;

   --  reads the whole catalogue (by copy) while a part is referenced
   procedure Restock (Q : in out Qty_Arr; Amount : Natural) is
      Snapshot : constant Catalogue := G;
   begin
      for E of Q loop
         E := E + Amount;
      end loop;
      Audit := Audit + Count (Snapshot.Items);
      G.Version := G.Version + 1;           --  same block, scalar write
   end Restock;

   --  releases the tail below the referenced item
   procedure Discontinue_After (Price : in out Natural) is
   begin
      Price := Price * 2;
      G.Items.Next.Next := null;
   end Discontinue_After;

   --  replaces the backup (a sibling of Items) with a copy of Items
   procedure Snapshot_Then_Edit (Code : in out String) is
   begin
      G.Backup := G.Items;
      Code (Code'First) := 'X';
      Scratch := null;                      --  unrelated optional
   end Snapshot_Then_Edit;

   --  receives a whole item list by reference; replaces the copy of it
   procedure Compare (L : null or Item) is
   begin
      Scratch := L;
      Scratch.Price := 0;
      Audit := Audit + (if L.Price /= Scratch.Price then 1 else 0);
   end Compare;

   --  function with an in out parameter that pops from a part
   function Pop (L : in out null or Item) return String is
      C : constant String := L.Code;
   begin
      L := L.Next;
      return C;
   end Pop;

   procedure Show (Title : String) is
      Cur : null or Item := G.Items;
   begin
      Put (Title & " v" & G.Version'Image & ":");
      while Cur /= null loop
         Put (" " & Cur.Code & Cur.Qty'Reduce ("+", 0)'Image & "$"
              & Cur.Price'Image);
         Cur := Cur.Next;
      end loop;
      New_Line;
   end Show;

begin
   G := Catalogue'(Items => null, Backup => null, Version => 1);
   for C of String'("dcba") loop
      G.Items := Item'(Code => (1 .. 4 => C), Price => 10, Next => G.Items,
                       others => <>);
   end loop;
   Show ("start");

   Restock (G.Items.Next.Qty, 5);
   Restock (G.Items.Qty, 1);
   Show ("restocked");

   Discontinue_After (G.Items.Next.Price);
   Show ("discontinued");

   Snapshot_Then_Edit (G.Items.Code);
   Put_Line ("backup " & G.Backup.Code & " count" & Count (G.Backup)'Image);

   Compare (G.Items);
   Compare (G.Backup.Next);
   Put_Line ("audit" & Audit'Image & " scratch " & Scratch.Code);

   for E of G.Items.Qty loop
      E := E + 1;
      G.Backup := null;                     --  sibling of Items
      Scratch := G.Items.Next;              --  copy of a part
   end loop;
   Show ("looped");

   for E of G.Items.Next.Qty loop
      if E > 0 then
         G.Items.Next.Next := G.Items;      --  below the iterated block
      end if;
   end loop;
   Show ("relinked");

   --  "popped " & Pop (G.Items.Next) & " then " & Pop (G.Items) raises
   --  Program_Error with the check on (see repro/r05)
   declare
      First : constant String := Pop (G.Items.Next);
   begin
      Put_Line ("popped " & First & " then " & Pop (G.Items));
   end;
   Show ("popped");
   Put_Line ("total qty" & Total_Qty (G.Items)'Image
             & " scratch total" & Total_Qty (Scratch)'Image);
   G := null;
   Scratch := null;
end Opt_Corpus_C20_Inventory;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: start v 1: aaaa 0$ 10 bbbb 0$ 10 cccc 0$ 10 dddd 0$ 10
--  OUTPUT: restocked v 3: aaaa 3$ 10 bbbb 15$ 10 cccc 0$ 10 dddd 0$ 10
--  OUTPUT: discontinued v 3: aaaa 3$ 10 bbbb 15$ 20
--  OUTPUT: backup aaaa count 2
--  OUTPUT: audit 10 scratch bbbb
--  OUTPUT: looped v 3: Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: relinked v 3: Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: popped bbbb then Xaaa
--  OUTPUT: popped v 3: Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: total qty 63 scratch total 15

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: start v 1: aaaa 0$ 10 bbbb 0$ 10 cccc 0$ 10 dddd 0$ 10
--  OUTPUT: restocked v 3: aaaa 3$ 10 bbbb 15$ 10 cccc 0$ 10 dddd 0$ 10
--  OUTPUT: discontinued v 3: aaaa 3$ 10 bbbb 15$ 20
--  OUTPUT: backup aaaa count 2
--  OUTPUT: audit 10 scratch bbbb
--  OUTPUT: looped v 3: Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: relinked v 3: Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: popped bbbb then Xaaa
--  OUTPUT: popped v 3: Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: total qty 63 scratch total 15

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: start v 1: aaaa 0$ 10 bbbb 0$ 10 cccc 0$ 10 dddd 0$ 10
--  OUTPUT: restocked v 3: aaaa 3$ 10 bbbb 15$ 10 cccc 0$ 10 dddd 0$ 10
--  OUTPUT: discontinued v 3: aaaa 3$ 10 bbbb 15$ 20
--  OUTPUT: backup aaaa count 2
--  OUTPUT: audit 10 scratch bbbb
--  OUTPUT: looped v 3: Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: relinked v 3: Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: popped bbbb then Xaaa
--  OUTPUT: popped v 3: Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: total qty 63 scratch total 15

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: start v 1: aaaa 0$ 10 bbbb 0$ 10 cccc 0$ 10 dddd 0$ 10
--  OUTPUT: restocked v 3: aaaa 3$ 10 bbbb 15$ 10 cccc 0$ 10 dddd 0$ 10
--  OUTPUT: discontinued v 3: aaaa 3$ 10 bbbb 15$ 20
--  OUTPUT: backup aaaa count 2
--  OUTPUT: audit 10 scratch bbbb
--  OUTPUT: looped v 3: Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: relinked v 3: Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: popped bbbb then Xaaa
--  OUTPUT: popped v 3: Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20 Xaaa 6$ 10 bbbb 15$ 20
--  OUTPUT: total qty 63 scratch total 15
