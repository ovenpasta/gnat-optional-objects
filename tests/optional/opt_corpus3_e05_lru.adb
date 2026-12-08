--  Review 8 corpus program (tools/review8/c/src/e05_lru.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Two LRU caches driven by the same deterministic request stream and
--  checked against each other.
--  Cache A: a slot array of optional entries linked into a recency list by
--  indices, plus hash buckets that are optional chains mapping keys to
--  slots; each entry owns an optional payload with a bounded optional
--  history of previous versions.
--  Cache B: a single optional linked list kept in recency order
--  (move-to-front by unlinking and re-prepending, eviction of the last).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E05_Lru is

   Capacity : constant := 6;
   N_Buckets : constant := 5;

   type Version is record
      Data : Integer;
      Next : null or Version;
   end record;
   subtype History is null or Version;

   type Payload is record
      Data     : Integer;
      Writes   : Positive := 1;
      Previous : History;
   end record;

   type Slot is record
      Key        : Integer;
      Value      : null or Payload;
      Prev, Next : Natural := 0;
   end record;

   type Chain is record
      Key  : Integer;
      Pos  : Positive;
      Next : null or Chain;
   end record;
   subtype Chain_List is null or Chain;

   type Slot_Array is array (1 .. Capacity) of null or Slot;
   type Bucket_Array is array (0 .. N_Buckets - 1) of Chain_List;

   type Cache is record
      Slots      : Slot_Array;
      Buckets    : Bucket_Array;
      Head, Tail : Natural := 0;
      Count      : Natural := 0;
      Hits       : Natural := 0;
      Misses     : Natural := 0;
      Evictions  : Natural := 0;
   end record;

   function Hash (K : Integer) return Natural is (K mod N_Buckets);

   function Find_Slot (L : Chain_List; K : Integer) return Natural is
     (if L = null then 0 elsif L.Key = K then L.Pos else Find_Slot (L.Next, K));

   procedure Remove_Key (L : in out Chain_List; K : Integer) is
   begin
      if L = null then
         raise Program_Error with "key not in chain";
      elsif L.Key = K then
         L := L.Next;
      else
         Remove_Key (L.Next, K);
      end if;
   end Remove_Key;

   procedure Truncate (H : in out History; Keep : Natural) is
   begin
      if H /= null then
         if Keep = 0 then
            H := null;
         else
            Truncate (H.Next, Keep - 1);
         end if;
      end if;
   end Truncate;

   procedure Unlink (C : in out Cache; I : Positive) is
      P : constant Natural := C.Slots (I).Prev;
      N : constant Natural := C.Slots (I).Next;
   begin
      if P = 0 then
         C.Head := N;
      else
         C.Slots (P).Next := N;
      end if;
      if N = 0 then
         C.Tail := P;
      else
         C.Slots (N).Prev := P;
      end if;
      C.Slots (I).Prev := 0;
      C.Slots (I).Next := 0;
   end Unlink;

   procedure Push_Front (C : in out Cache; I : Positive) is
   begin
      C.Slots (I).Prev := 0;
      C.Slots (I).Next := C.Head;
      if C.Head /= 0 then
         C.Slots (C.Head).Prev := I;
      end if;
      C.Head := I;
      if C.Tail = 0 then
         C.Tail := I;
      end if;
   end Push_Front;

   procedure Get (C : in out Cache; K : Integer; Found : out Boolean;
                  V : out Integer) is
      I : constant Natural := Find_Slot (C.Buckets (Hash (K)), K);
   begin
      if I = 0 then
         C.Misses := C.Misses + 1;
         Found := False;
         V := 0;
      else
         C.Hits := C.Hits + 1;
         Found := True;
         V := C.Slots (I).Value.Data;
         Unlink (C, I);
         Push_Front (C, I);
      end if;
   end Get;

   procedure Put (C : in out Cache; K : Integer; V : Integer) is
      I : Natural := Find_Slot (C.Buckets (Hash (K)), K);
   begin
      if I /= 0 then
         C.Slots (I).Value.Previous :=
           Version'(Data => C.Slots (I).Value.Data,
                    Next => C.Slots (I).Value.Previous);
         Truncate (C.Slots (I).Value.Previous, 3);
         C.Slots (I).Value.Data := V;
         C.Slots (I).Value.Writes := C.Slots (I).Value.Writes + 1;
         Unlink (C, I);
         Push_Front (C, I);
         return;
      end if;
      if C.Count = Capacity then
         I := C.Tail;
         Unlink (C, I);
         Remove_Key (C.Buckets (Hash (C.Slots (I).Key)), C.Slots (I).Key);
         C.Slots (I) := null;
         C.Evictions := C.Evictions + 1;
         C.Count := C.Count - 1;
      else
         for J in C.Slots'Range loop
            if C.Slots (J) = null then
               I := J;
               exit;
            end if;
         end loop;
      end if;
      C.Slots (I) := Slot'(Key   => K,
                           Value => Payload'(Data => V, Writes => 1,
                                             Previous => null),
                           Prev  => 0,
                           Next  => 0);
      C.Buckets (Hash (K)) :=
        Chain'(Key => K, Pos => I, Next => C.Buckets (Hash (K)));
      Push_Front (C, I);
      C.Count := C.Count + 1;
   end Put;

   procedure Delete (C : in out Cache; K : Integer) is
      I : constant Natural := Find_Slot (C.Buckets (Hash (K)), K);
   begin
      if I /= 0 then
         Unlink (C, I);
         Remove_Key (C.Buckets (Hash (K)), K);
         C.Slots (I) := null;
         C.Count := C.Count - 1;
      end if;
   end Delete;

   function History_Image (H : History) return String is
     (if H = null then "" else H.Data'Image & History_Image (H.Next));

   function Order (C : Cache) return String is
      function From (I : Natural) return String is
        (if I = 0 then ""
         else C.Slots (I).Key'Image & From (C.Slots (I).Next));
   begin
      return "[" & From (C.Head) & " ]";
   end Order;

   procedure Check_Links (C : Cache) is
      I, Prev, N : Natural;
   begin
      I := C.Head;
      Prev := 0;
      N := 0;
      while I /= 0 loop
         if C.Slots (I).Prev /= Prev then
            Put_Line ("  broken back link at slot" & I'Image);
         end if;
         if Find_Slot (C.Buckets (Hash (C.Slots (I).Key)), C.Slots (I).Key)
           /= I
         then
            Put_Line ("  bucket mismatch for key" & C.Slots (I).Key'Image);
         end if;
         Prev := I;
         I := C.Slots (I).Next;
         N := N + 1;
      end loop;
      if Prev /= C.Tail or else N /= C.Count then
         Put_Line ("  bad tail or count");
      end if;
   end Check_Links;

   ---------------------------------
   -- Cache B: one recency list --
   ---------------------------------

   type Node is record
      Key, Data : Integer;
      Next      : null or Node;
   end record;
   subtype List is null or Node;

   type Simple_Cache is record
      Items                   : List;
      Count                   : Natural := 0;
      Hits, Misses, Evictions : Natural := 0;
   end record;

   procedure Take (L : in out List; K : Integer; Taken : out List) is
   begin
      if L = null then
         Taken := null;
      elsif L.Key = K then
         Taken := Node'(Key => L.Key, Data => L.Data, Next => null);
         L := L.Next;
      else
         Take (L.Next, K, Taken);
      end if;
   end Take;

   procedure Drop_Last (L : in out List) is
   begin
      if L.Next = null then
         L := null;
      else
         Drop_Last (L.Next);
      end if;
   end Drop_Last;

   procedure Get (C : in out Simple_Cache; K : Integer; Found : out Boolean;
                  V : out Integer) is
      T : List;
   begin
      Take (C.Items, K, T);
      if T = null then
         C.Misses := C.Misses + 1;
         Found := False;
         V := 0;
      else
         C.Hits := C.Hits + 1;
         Found := True;
         V := T.Data;
         T.Next := C.Items;
         C.Items := T;
      end if;
   end Get;

   procedure Put (C : in out Simple_Cache; K : Integer; V : Integer) is
      T : List;
   begin
      Take (C.Items, K, T);
      if T = null then
         if C.Count = Capacity then
            Drop_Last (C.Items);
            C.Evictions := C.Evictions + 1;
         else
            C.Count := C.Count + 1;
         end if;
         T := Node'(Key => K, Data => V, Next => null);
      end if;
      T.Data := V;
      T.Next := C.Items;
      C.Items := T;
   end Put;

   procedure Delete (C : in out Simple_Cache; K : Integer) is
      T : List;
   begin
      Take (C.Items, K, T);
      if T /= null then
         C.Count := C.Count - 1;
      end if;
   end Delete;

   function Order (C : Simple_Cache) return String is
      Cur : List;
      function Img (L : List) return String is
        (if L = null then "" else L.Key'Image & Img (L.Next));
   begin
      Cur := C.Items;
      return "[" & Img (Cur) & " ]";
   end Order;

   ------------
   -- Driver --
   ------------

   type Big is mod 2**32;
   Seed : Big := 12345;

   function Rand (N : Positive) return Natural is
   begin
      Seed := (Seed * 1103515245 + 12345) mod 2**31;
      return Natural ((Seed / 65536) mod Big (N));
   end Rand;

   A : Cache;
   B : Simple_Cache;
   Mismatches : Natural := 0;

begin
   for Step in 1 .. 300 loop
      declare
         K  : constant Integer := Rand (11);
         Op : constant Natural := Rand (10);
         FA, FB : Boolean;
         VA, VB : Integer;
      begin
         if Op < 3 then
            Put (A, K, Step);
            Put (B, K, Step);
         elsif Op = 3 then
            Delete (A, K);
            Delete (B, K);
         else
            Get (A, K, FA, VA);
            Get (B, K, FB, VB);
            if FA /= FB or else VA /= VB then
               Mismatches := Mismatches + 1;
               Put_Line ("mismatch at step" & Step'Image);
            end if;
         end if;
         if Step mod 50 = 0 then
            Put_Line ("step" & Step'Image & ": A " & Order (A));
            Put_Line ("step" & Step'Image & ": B " & Order (B));
            Check_Links (A);
         end if;
      end;
   end loop;
   Put_Line ("A hits" & A.Hits'Image & " misses" & A.Misses'Image
             & " evictions" & A.Evictions'Image & " count" & A.Count'Image);
   Put_Line ("B hits" & B.Hits'Image & " misses" & B.Misses'Image
             & " evictions" & B.Evictions'Image & " count" & B.Count'Image);
   Put_Line ("mismatches:" & Mismatches'Image);
   for I in A.Slots'Range loop
      if A.Slots (I) /= null then
         Put_Line ("slot" & I'Image & ": key" & A.Slots (I).Key'Image
                   & " data" & A.Slots (I).Value.Data'Image
                   & " writes" & A.Slots (I).Value.Writes'Image
                   & " history" & History_Image (A.Slots (I).Value.Previous));
      end if;
   end loop;
   declare
      Snapshot : constant Cache := A;
   begin
      for K in 0 .. 10 loop
         Delete (A, K);
      end loop;
      Put_Line ("after clearing: " & Order (A) & " count" & A.Count'Image);
      A := Snapshot;
      Put_Line ("restored: " & Order (A) & " count" & A.Count'Image);
      Check_Links (A);
   end;
end Opt_Corpus3_E05_Lru;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: step 50: A [ 2 7 8 9 10 0 ]
--  OUTPUT: step 50: B [ 2 7 8 9 10 0 ]
--  OUTPUT: step 100: A [ 9 1 2 0 4 3 ]
--  OUTPUT: step 100: B [ 9 1 2 0 4 3 ]
--  OUTPUT: step 150: A [ 4 9 2 5 8 1 ]
--  OUTPUT: step 150: B [ 4 9 2 5 8 1 ]
--  OUTPUT: step 200: A [ 3 8 7 10 4 2 ]
--  OUTPUT: step 200: B [ 3 8 7 10 4 2 ]
--  OUTPUT: step 250: A [ 0 8 10 4 6 9 ]
--  OUTPUT: step 250: B [ 0 8 10 4 6 9 ]
--  OUTPUT: step 300: A [ 8 6 10 2 4 7 ]
--  OUTPUT: step 300: B [ 8 6 10 2 4 7 ]
--  OUTPUT: A hits 103 misses 89 evictions 30 count 6
--  OUTPUT: B hits 103 misses 89 evictions 30 count 6
--  OUTPUT: mismatches: 0
--  OUTPUT: slot 1: key 2 data 289 writes 1 history
--  OUTPUT: slot 2: key 7 data 274 writes 2 history 257
--  OUTPUT: slot 3: key 8 data 222 writes 1 history
--  OUTPUT: slot 4: key 4 data 282 writes 1 history
--  OUTPUT: slot 5: key 10 data 277 writes 4 history 267 254 232
--  OUTPUT: slot 6: key 6 data 298 writes 2 history 293
--  OUTPUT: after clearing: [ ] count 0
--  OUTPUT: restored: [ 8 6 10 2 4 7 ] count 6

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: step 50: A [ 2 7 8 9 10 0 ]
--  OUTPUT: step 50: B [ 2 7 8 9 10 0 ]
--  OUTPUT: step 100: A [ 9 1 2 0 4 3 ]
--  OUTPUT: step 100: B [ 9 1 2 0 4 3 ]
--  OUTPUT: step 150: A [ 4 9 2 5 8 1 ]
--  OUTPUT: step 150: B [ 4 9 2 5 8 1 ]
--  OUTPUT: step 200: A [ 3 8 7 10 4 2 ]
--  OUTPUT: step 200: B [ 3 8 7 10 4 2 ]
--  OUTPUT: step 250: A [ 0 8 10 4 6 9 ]
--  OUTPUT: step 250: B [ 0 8 10 4 6 9 ]
--  OUTPUT: step 300: A [ 8 6 10 2 4 7 ]
--  OUTPUT: step 300: B [ 8 6 10 2 4 7 ]
--  OUTPUT: A hits 103 misses 89 evictions 30 count 6
--  OUTPUT: B hits 103 misses 89 evictions 30 count 6
--  OUTPUT: mismatches: 0
--  OUTPUT: slot 1: key 2 data 289 writes 1 history
--  OUTPUT: slot 2: key 7 data 274 writes 2 history 257
--  OUTPUT: slot 3: key 8 data 222 writes 1 history
--  OUTPUT: slot 4: key 4 data 282 writes 1 history
--  OUTPUT: slot 5: key 10 data 277 writes 4 history 267 254 232
--  OUTPUT: slot 6: key 6 data 298 writes 2 history 293
--  OUTPUT: after clearing: [ ] count 0
--  OUTPUT: restored: [ 8 6 10 2 4 7 ] count 6
