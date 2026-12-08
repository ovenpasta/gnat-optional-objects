--  Corpus 2 (tools/review7/c/src/d29_huffman.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  SWITCHES: -gnatwJ
--  Huffman coding: frequency count, a sorted optional list of trees used as
--  a priority queue, tree building by repeatedly merging the two lightest
--  trees, code table extraction, encode/decode round trip.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D29_Huffman is

   type Tree is record
      Weight : Natural;
      Symbol : Character := ' ';
      Leaf   : Boolean := True;
      Zero   : null or Tree;
      One    : null or Tree;
   end record;

   type Queue_Cell is record
      Item : Tree;
      Next : null or Queue_Cell;
   end record;

   subtype Queue is null or Queue_Cell;

   procedure Enqueue (Q : in out Queue; T : Tree) is
   begin
      if Q = null or else T.Weight < Q.Item.Weight
        or else (T.Weight = Q.Item.Weight and then T.Leaf
                 and then not Q.Item.Leaf)
      then
         Q := Queue_Cell'(Item => T, Next => Q);
      else
         Enqueue (Q.Next, T);
      end if;
   end Enqueue;

   procedure Dequeue (Q : in out Queue; T : out Tree) is
   begin
      T := Q.Item;
      Q := Q.Next;
   end Dequeue;

   function Length (Q : Queue) return Natural is
     (if Q = null then 0 else 1 + Length (Q.Next));

   type Code_String is record
      Len  : Natural := 0;
      Bits : String (1 .. 32) := (others => ' ');
   end record;

   type Code_Table is array (Character) of Code_String;

   procedure Collect (T : Tree; Prefix : Code_String; Table : in out Code_Table) is
      P : Code_String := Prefix;
   begin
      if T.Leaf then
         if P.Len = 0 then
            P.Len := 1;
            P.Bits (1) := '0';
         end if;
         Table (T.Symbol) := P;
      else
         P.Len := P.Len + 1;
         P.Bits (P.Len) := '0';
         Collect (T.Zero, P, Table);
         P.Bits (P.Len) := '1';
         Collect (T.One, P, Table);
      end if;
   end Collect;

   function Build (Text : String) return Tree is
      Freq : array (Character) of Natural := (others => 0);
      Q    : Queue;
      A, B : Tree;
   begin
      for C of Text loop
         Freq (C) := Freq (C) + 1;
      end loop;
      for C in Character loop
         if Freq (C) > 0 then
            Enqueue (Q, Tree'(Weight => Freq (C), Symbol => C, others => <>));
         end if;
      end loop;
      while Length (Q) > 1 loop
         Dequeue (Q, A);
         Dequeue (Q, B);
         Enqueue (Q, Tree'(Weight => A.Weight + B.Weight, Symbol => ' ',
                           Leaf => False, Zero => A, One => B));
      end loop;
      Dequeue (Q, A);
      return A;
   end Build;

   function Encode (Text : String; Table : Code_Table) return String is
      Total : Natural := 0;
   begin
      for C of Text loop
         Total := Total + Table (C).Len;
      end loop;
      declare
         R    : String (1 .. Total);
         Last : Natural := 0;
      begin
         for C of Text loop
            R (Last + 1 .. Last + Table (C).Len) :=
              Table (C).Bits (1 .. Table (C).Len);
            Last := Last + Table (C).Len;
         end loop;
         return R;
      end;
   end Encode;

   function Decode (Bits : String; Root : Tree) return String is
      R    : String (1 .. Bits'Length);
      Last : Natural := 0;
      Cur  : null or Tree := Root;
   begin
      if Root.Leaf then
         return (1 .. Bits'Length => Root.Symbol);
      end if;
      for B of Bits loop
         Cur := (if B = '0' then Cur.Zero else Cur.One);
         if Cur.Leaf then
            Last := Last + 1;
            R (Last) := Cur.Symbol;
            Cur := Root;
         end if;
      end loop;
      return R (1 .. Last);
   end Decode;

   function Depth (T : null or Tree) return Natural is
     (if T = null then 0 else 1 + Natural'Max (Depth (T.Zero), Depth (T.One)));

   function Leaves (T : null or Tree) return Natural is
     (if T = null then 0 elsif T.Leaf then 1
      else Leaves (T.Zero) + Leaves (T.One));

   procedure Test (Text : String) is
      Root  : constant Tree := Build (Text);
      Table : Code_Table;
      Empty : Code_String;
   begin
      Collect (Root, Empty, Table);
      declare
         Enc : constant String := Encode (Text, Table);
         Dec : constant String := Decode (Enc, Root);
      begin
         Put_Line ("text length" & Text'Length'Image & " bits" & Enc'Length'Image
                   & " leaves" & Leaves (Root)'Image & " depth" & Depth (Root)'Image
                   & " weight" & Root.Weight'Image
                   & " roundtrip " & Boolean'Image (Dec = Text));
         if Text'Length <= 12 then
            Put_Line ("  " & Enc);
         end if;
      end;
   end Test;

begin
   Test ("abracadabra");
   Test ("aaaa");
   Test ("the quick brown fox jumps over the lazy dog");
   Test ("mississippi river banks are muddy in the spring time");
   declare
      Long : String (1 .. 2000);
   begin
      for I in Long'Range loop
         Long (I) := Character'Val (Character'Pos ('a') + (I * I + 3 * I) mod 19);
      end loop;
      Test (Long);
   end;
end Opt_Corpus2_D29_Huffman;


--  TEST: run -gnatX0 -gnatwJ
--  VALGRIND
--  OUTPUT: text length 11 bits 23 leaves 5 depth 4 weight 11 roundtrip TRUE
--  OUTPUT:   01101110100010101101110
--  OUTPUT: text length 4 bits 4 leaves 1 depth 1 weight 4 roundtrip TRUE
--  OUTPUT:   0000
--  OUTPUT: text length 43 bits 192 leaves 27 depth 6 weight 43 roundtrip TRUE
--  OUTPUT: text length 52 bits 199 leaves 18 depth 6 weight 52 roundtrip TRUE
--  OUTPUT: text length 2000 bits 6735 leaves 10 depth 5 weight 2000 roundtrip TRUE

--  TEST: run -gnatX0 -O2 -gnatwJ
--  VALGRIND
--  OUTPUT: text length 11 bits 23 leaves 5 depth 4 weight 11 roundtrip TRUE
--  OUTPUT:   01101110100010101101110
--  OUTPUT: text length 4 bits 4 leaves 1 depth 1 weight 4 roundtrip TRUE
--  OUTPUT:   0000
--  OUTPUT: text length 43 bits 192 leaves 27 depth 6 weight 43 roundtrip TRUE
--  OUTPUT: text length 52 bits 199 leaves 18 depth 6 weight 52 roundtrip TRUE
--  OUTPUT: text length 2000 bits 6735 leaves 10 depth 5 weight 2000 roundtrip TRUE

--  TEST: run -gnatX0 -gnatp -gnatwJ
--  OUTPUT: text length 11 bits 23 leaves 5 depth 4 weight 11 roundtrip TRUE
--  OUTPUT:   01101110100010101101110
--  OUTPUT: text length 4 bits 4 leaves 1 depth 1 weight 4 roundtrip TRUE
--  OUTPUT:   0000
--  OUTPUT: text length 43 bits 192 leaves 27 depth 6 weight 43 roundtrip TRUE
--  OUTPUT: text length 52 bits 199 leaves 18 depth 6 weight 52 roundtrip TRUE
--  OUTPUT: text length 2000 bits 6735 leaves 10 depth 5 weight 2000 roundtrip TRUE

--  TEST: run -gnatX0 -gnatp -O2 -gnatwJ
--  OUTPUT: text length 11 bits 23 leaves 5 depth 4 weight 11 roundtrip TRUE
--  OUTPUT:   01101110100010101101110
--  OUTPUT: text length 4 bits 4 leaves 1 depth 1 weight 4 roundtrip TRUE
--  OUTPUT:   0000
--  OUTPUT: text length 43 bits 192 leaves 27 depth 6 weight 43 roundtrip TRUE
--  OUTPUT: text length 52 bits 199 leaves 18 depth 6 weight 52 roundtrip TRUE
--  OUTPUT: text length 2000 bits 6735 leaves 10 depth 5 weight 2000 roundtrip TRUE
