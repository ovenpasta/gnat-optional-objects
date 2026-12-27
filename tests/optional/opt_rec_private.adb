--  Recursive record types with a private view: the full view has an optional
--  component of the type itself ("L : null or T" used to be rejected with
--  '"" is undefined'). Three packages with the same operations: no other null
--  inclusion (None), one in the visible part, before the full view (Before,
--  whose wrapper must also be that of the component), one after the full view
--  (After); a fourth one, Pub, has no private view, and gives the expected
--  output. Copies are deep, equality compares the values, 'Move, pins and
--  the finalization of a long list are as for a type without private view.

with Ada.Finalization;
with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Rec_Private is

   Live : Integer := 0;

   package Counted is
      type Cnt is new Ada.Finalization.Controlled with null record;
      overriding procedure Initialize (X : in out Cnt);
      overriding procedure Adjust     (X : in out Cnt);
      overriding procedure Finalize   (X : in out Cnt);
   end Counted;

   package body Counted is
      overriding procedure Initialize (X : in out Cnt) is
      begin
         Live := Live + 1;
      end Initialize;

      overriding procedure Adjust (X : in out Cnt) is
      begin
         Live := Live + 1;
      end Adjust;

      overriding procedure Finalize (X : in out Cnt) is
      begin
         Live := Live - 1;
      end Finalize;
   end Counted;

   --  The same client for all the packages. The generic unit itself has a
   --  null inclusion of the actual type.

   generic
      type T is private;
      with function Cons (K : Integer; L : T) return T;
      with function Nil (K : Integer) return T;
      with function Sum (X : T) return Integer;
      with function Next (X : T) return T;
      with function Long (N : Positive) return T;
      with procedure Bump (X : in out T);
      with procedure Pins;
      First : T;
   procedure Check (Name : String);

   procedure Check (Name : String) is
      procedure Run is
         A : T := Cons (1, Cons (2, Nil (3)));
         B : T := A;
         O : null or T := A;
         P : null or T;

         type Holder is record
            I : Integer := 0;
            V : null or T;
         end record;

         type Pair is array (1 .. 2) of null or T;

         H, G : Holder;
         X, Y : Pair;

         procedure Clear (V : T) is
         begin
            O := null;
            Put_Line ("not reached" & Sum (V)'Image);
         end Clear;

      begin
         Put_Line (Name & Sum (A)'Image & Sum (Next (A))'Image
                   & Sum (First)'Image);

         Bump (B);
         Put_Line ("copy" & Sum (A)'Image & Sum (B)'Image & " "
                   & Boolean'Image (A = B) & " " & Boolean'Image (O = A));

         P := O'Move;
         Put_Line ("move " & Boolean'Image (O = null) & Sum (P)'Image);

         H := (1, P);
         G := H;
         Bump (G.V);
         Put_Line ("records " & Boolean'Image (G = H) & Sum (H.V)'Image
                   & Sum (G.V)'Image);

         X := (A, null);
         Y := X;
         Put_Line ("arrays " & Boolean'Image (X = Y));
         Y (2) := Next (B);
         Put_Line ("arrays " & Boolean'Image (X = Y) & Sum (Y (2))'Image);

         O := A;
         begin
            Clear (O);
         exception
            when Program_Error => Put_Line ("pinned " & Sum (O)'Image);
         end;
         O := null;
         begin
            Put_Line ("not reached" & Sum (O)'Image);
         exception
            when Constraint_Error => Put_Line ("null");
         end;

         Pins;
         O := Long (500);
         P := O;
         Put_Line ("long" & Sum (O)'Image & " " & Boolean'Image (O = P));
      end Run;

      Before : constant Integer := Live;
   begin
      Run;
      Put_Line ("leaked" & Integer'Image (Live - Before));
   end Check;

   --  No other null inclusion

   package None is
      type T is private;
      Nine : constant T;
      function Cons (K : Integer; L : T) return T;
      function Nil (K : Integer) return T;
      function Sum (X : T) return Integer;
      function Next (X : T) return T;
      function Long (N : Positive) return T;
      procedure Bump (X : in out T);
      procedure Pins;
   private
      type T is record
         K : Integer := 1;
         C : Counted.Cnt;
         L : null or T;
      end record;
      Nine : constant T := (K => 9, C => <>, L => null);
   end None;

   package body None is
      function Cons (K : Integer; L : T) return T is ((K => K, C => <>, L => L));
      function Nil (K : Integer) return T is ((K => K, others => <>));

      function Sum (X : T) return Integer is
        (X.K + (if X.L = null then 0 else Sum (X.L)));

      function Next (X : T) return T is (X.L);

      function Long (N : Positive) return T is
         R : null or T;
      begin
         for I in 1 .. N loop
            R := T'(K => I, C => <>, L => R'Move);
         end loop;

         return R;
      end Long;

      procedure Bump (X : in out T) is
      begin
         X.K := X.K + 100;

         if X.L /= null then
            Bump (X.L);
         end if;
      end Bump;

      procedure Pins is
         V : T := Cons (1, Cons (2, Nil (3)));

         procedure Cut (X : in out T) is
         begin
            V.L := null;
            X.K := 0;
         end Cut;

      begin
         begin
            Cut (V.L);
            Put_Line ("not reached");
         exception
            when Program_Error => Put_Line ("pinned part" & Sum (V)'Image);
         end;

         V.L := V.L.L;
         Put_Line ("unlinked" & Sum (V)'Image);
      end Pins;
   end None;

   --  A null inclusion of the partial view, before the full view

   package Before is
      type T is private;
      function Rest (X : T) return null or T;
      Nine : constant T;
      function Cons (K : Integer; L : T) return T;
      function Nil (K : Integer) return T;
      function Sum (X : T) return Integer;
      function Next (X : T) return T;
      function Long (N : Positive) return T;
      procedure Bump (X : in out T);
      procedure Pins;
   private
      type T is record
         K : Integer := 1;
         C : Counted.Cnt;
         L : null or T;
      end record;
      Nine : constant T := (K => 9, C => <>, L => null);
   end Before;

   package body Before is
      function Rest (X : T) return null or T is (X.L);

      function Cons (K : Integer; L : T) return T is ((K => K, C => <>, L => L));
      function Nil (K : Integer) return T is ((K => K, others => <>));

      function Sum (X : T) return Integer is
        (X.K + (if X.L = null then 0 else Sum (X.L)));

      function Next (X : T) return T is (X.L);

      function Long (N : Positive) return T is
         R : null or T;
      begin
         for I in 1 .. N loop
            R := T'(K => I, C => <>, L => R'Move);
         end loop;

         return R;
      end Long;

      procedure Bump (X : in out T) is
      begin
         X.K := X.K + 100;

         if X.L /= null then
            Bump (X.L);
         end if;
      end Bump;

      procedure Pins is
         V : T := Cons (1, Cons (2, Nil (3)));

         procedure Cut (X : in out T) is
         begin
            V.L := null;
            X.K := 0;
         end Cut;

      begin
         begin
            Cut (V.L);
            Put_Line ("not reached");
         exception
            when Program_Error => Put_Line ("pinned part" & Sum (V)'Image);
         end;

         V.L := V.L.L;
         Put_Line ("unlinked" & Sum (V)'Image);
      end Pins;
   end Before;

   --  Null inclusions of the full view, after it

   package After is
      type T is private;
      Nine : constant T;
      function Cons (K : Integer; L : T) return T;
      function Nil (K : Integer) return T;
      function Sum (X : T) return Integer;
      function Next (X : T) return T;
      function Long (N : Positive) return T;
      procedure Bump (X : in out T);
      procedure Pins;
   private
      type T is record
         K : Integer := 1;
         C : Counted.Cnt;
         L : null or T;
      end record;
      Nine : constant T := (K => 9, C => <>, L => null);
      function Rest (X : T) return null or T;
   end After;

   package body After is
      function Rest (X : T) return null or T is (X.L);

      function Cons (K : Integer; L : T) return T is ((K => K, C => <>, L => L));
      function Nil (K : Integer) return T is ((K => K, others => <>));

      function Sum (X : T) return Integer is
        (X.K + (if X.L = null then 0 else Sum (X.L)));

      function Next (X : T) return T is (X.L);

      function Long (N : Positive) return T is
         R : null or T;
      begin
         for I in 1 .. N loop
            R := T'(K => I, C => <>, L => R'Move);
         end loop;

         return R;
      end Long;

      procedure Bump (X : in out T) is
      begin
         X.K := X.K + 100;

         if X.L /= null then
            Bump (X.L);
         end if;
      end Bump;

      procedure Pins is
         V : T := Cons (1, Cons (2, Nil (3)));

         procedure Cut (X : in out T) is
         begin
            V.L := null;
            X.K := 0;
         end Cut;

      begin
         begin
            Cut (V.L);
            Put_Line ("not reached");
         exception
            when Program_Error => Put_Line ("pinned part" & Sum (V)'Image);
         end;

         V.L := V.L.L;
         Put_Line ("unlinked" & Sum (V)'Image);
      end Pins;
   end After;

   --  No private view

   package Pub is
      type T is record
         K : Integer := 1;
         C : Counted.Cnt;
         L : null or T;
      end record;
      Nine : constant T := (K => 9, C => <>, L => null);
      function Rest (X : T) return null or T;
      function Cons (K : Integer; L : T) return T;
      function Nil (K : Integer) return T;
      function Sum (X : T) return Integer;
      function Next (X : T) return T;
      function Long (N : Positive) return T;
      procedure Bump (X : in out T);
      procedure Pins;
   end Pub;

   package body Pub is
      function Rest (X : T) return null or T is (X.L);

      function Cons (K : Integer; L : T) return T is ((K => K, C => <>, L => L));
      function Nil (K : Integer) return T is ((K => K, others => <>));

      function Sum (X : T) return Integer is
        (X.K + (if X.L = null then 0 else Sum (X.L)));

      function Next (X : T) return T is (X.L);

      function Long (N : Positive) return T is
         R : null or T;
      begin
         for I in 1 .. N loop
            R := T'(K => I, C => <>, L => R'Move);
         end loop;

         return R;
      end Long;

      procedure Bump (X : in out T) is
      begin
         X.K := X.K + 100;

         if X.L /= null then
            Bump (X.L);
         end if;
      end Bump;

      procedure Pins is
         V : T := Cons (1, Cons (2, Nil (3)));

         procedure Cut (X : in out T) is
         begin
            V.L := null;
            X.K := 0;
         end Cut;

      begin
         begin
            Cut (V.L);
            Put_Line ("not reached");
         exception
            when Program_Error => Put_Line ("pinned part" & Sum (V)'Image);
         end;

         V.L := V.L.L;
         Put_Line ("unlinked" & Sum (V)'Image);
      end Pins;
   end Pub;

   procedure Check_None is new Check
     (None.T, None.Cons, None.Nil, None.Sum, None.Next, None.Long, None.Bump,
      None.Pins, None.Nine);
   procedure Check_Before is new Check
     (Before.T, Before.Cons, Before.Nil, Before.Sum, Before.Next,
      Before.Long, Before.Bump, Before.Pins, Before.Nine);
   procedure Check_After is new Check
     (After.T, After.Cons, After.Nil, After.Sum, After.Next, After.Long,
      After.Bump, After.Pins, After.Nine);
   procedure Check_Pub is new Check
     (Pub.T, Pub.Cons, Pub.Nil, Pub.Sum, Pub.Next, Pub.Long, Pub.Bump,
      Pub.Pins, Pub.Nine);

   --  The wrapper is the same type for the package and its clients

   O : null or Before.T := Before.Rest (Before.Cons (4, Before.Nil (5)));

begin
   Check_None ("none");
   Check_Before ("before");
   Check_After ("after");
   Check_Pub ("pub");
   Put_Line ("rest" & Before.Sum (O)'Image);
   O := Before.Rest (O);
   declare
      use Before;
   begin
      Put_Line ("rest " & Boolean'Image (O = null));
   end;
end Opt_Rec_Private;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: none 6 5 9
--  OUTPUT: copy 6 306 FALSE TRUE
--  OUTPUT: move TRUE 6
--  OUTPUT: records FALSE 6 306
--  OUTPUT: arrays TRUE
--  OUTPUT: arrays FALSE 205
--  OUTPUT: pinned  6
--  OUTPUT: null
--  OUTPUT: pinned part 6
--  OUTPUT: unlinked 4
--  OUTPUT: long 125250 TRUE
--  OUTPUT: leaked 0
--  OUTPUT: before 6 5 9
--  OUTPUT: copy 6 306 FALSE TRUE
--  OUTPUT: move TRUE 6
--  OUTPUT: records FALSE 6 306
--  OUTPUT: arrays TRUE
--  OUTPUT: arrays FALSE 205
--  OUTPUT: pinned  6
--  OUTPUT: null
--  OUTPUT: pinned part 6
--  OUTPUT: unlinked 4
--  OUTPUT: long 125250 TRUE
--  OUTPUT: leaked 0
--  OUTPUT: after 6 5 9
--  OUTPUT: copy 6 306 FALSE TRUE
--  OUTPUT: move TRUE 6
--  OUTPUT: records FALSE 6 306
--  OUTPUT: arrays TRUE
--  OUTPUT: arrays FALSE 205
--  OUTPUT: pinned  6
--  OUTPUT: null
--  OUTPUT: pinned part 6
--  OUTPUT: unlinked 4
--  OUTPUT: long 125250 TRUE
--  OUTPUT: leaked 0
--  OUTPUT: pub 6 5 9
--  OUTPUT: copy 6 306 FALSE TRUE
--  OUTPUT: move TRUE 6
--  OUTPUT: records FALSE 6 306
--  OUTPUT: arrays TRUE
--  OUTPUT: arrays FALSE 205
--  OUTPUT: pinned  6
--  OUTPUT: null
--  OUTPUT: pinned part 6
--  OUTPUT: unlinked 4
--  OUTPUT: long 125250 TRUE
--  OUTPUT: leaked 0
--  OUTPUT: rest 5
--  OUTPUT: rest TRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  VALGRIND
--  OUTPUT: none 6 5 9
--  OUTPUT: copy 6 306 FALSE TRUE
--  OUTPUT: move TRUE 6
--  OUTPUT: records FALSE 6 306
--  OUTPUT: arrays TRUE
--  OUTPUT: arrays FALSE 205
--  OUTPUT: pinned  6
--  OUTPUT: null
--  OUTPUT: pinned part 6
--  OUTPUT: unlinked 4
--  OUTPUT: long 125250 TRUE
--  OUTPUT: leaked 0
--  OUTPUT: before 6 5 9
--  OUTPUT: copy 6 306 FALSE TRUE
--  OUTPUT: move TRUE 6
--  OUTPUT: records FALSE 6 306
--  OUTPUT: arrays TRUE
--  OUTPUT: arrays FALSE 205
--  OUTPUT: pinned  6
--  OUTPUT: null
--  OUTPUT: pinned part 6
--  OUTPUT: unlinked 4
--  OUTPUT: long 125250 TRUE
--  OUTPUT: leaked 0
--  OUTPUT: after 6 5 9
--  OUTPUT: copy 6 306 FALSE TRUE
--  OUTPUT: move TRUE 6
--  OUTPUT: records FALSE 6 306
--  OUTPUT: arrays TRUE
--  OUTPUT: arrays FALSE 205
--  OUTPUT: pinned  6
--  OUTPUT: null
--  OUTPUT: pinned part 6
--  OUTPUT: unlinked 4
--  OUTPUT: long 125250 TRUE
--  OUTPUT: leaked 0
--  OUTPUT: pub 6 5 9
--  OUTPUT: copy 6 306 FALSE TRUE
--  OUTPUT: move TRUE 6
--  OUTPUT: records FALSE 6 306
--  OUTPUT: arrays TRUE
--  OUTPUT: arrays FALSE 205
--  OUTPUT: pinned  6
--  OUTPUT: null
--  OUTPUT: pinned part 6
--  OUTPUT: unlinked 4
--  OUTPUT: long 125250 TRUE
--  OUTPUT: leaked 0
--  OUTPUT: rest 5
--  OUTPUT: rest TRUE
