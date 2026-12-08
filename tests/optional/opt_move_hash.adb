--  Attribute Move (AI22-0164-3): examples of the proposal. A hash table
--  whose backbone is an array of optional lists is resized by moving every
--  node into a new backbone, and a list is reversed by moves: no payload is
--  copied (no Adjust), the number of live payloads (one per node, so one per
--  allocated block) does not change, and each payload is finalized once.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;     use Opt_Ctl;

procedure Opt_Move_Hash is

   type Node is record
      Key  : Natural;
      Val  : C;
      Next : null or Node;
   end record;

   type Backbone is array (Natural range <>) of null or Node;

   function Make (I : Integer) return C is
   begin
      return R : C do
         R.Id := I;
      end return;
   end Make;

   procedure Insert (B : in out Backbone; Key : Natural) is
      H : constant Natural := B'First + Key mod B'Length;
   begin
      B (H) := (Key => Key, Val => Make (Key), Next => B (H)'Move);
   end Insert;

   function Find (B : Backbone; Key : Natural) return Boolean is
      H : constant Natural := B'First + Key mod B'Length;

      function In_List (L : null or Node) return Boolean is
        (L /= null and then (L.Key = Key or else In_List (L.Next)));
   begin
      return In_List (B (H));
   end Find;

   function Count (B : Backbone) return Natural is
      function Length (L : null or Node) return Natural is
        (if L = null then 0 else 1 + Length (L.Next));
      N : Natural := 0;
   begin
      for I in B'Range loop
         N := N + Length (B (I));
      end loop;
      return N;
   end Count;

   --  Move every node of Old into New_B, which must be empty

   procedure Resize (Old : in out Backbone; New_B : in out Backbone) is
      Cur, Rest : null or Node;
      H         : Natural;
   begin
      for I in Old'Range loop
         Cur := Old (I)'Move;
         while Cur /= null loop
            Rest := Cur.Next'Move;
            H := New_B'First + Cur.Key mod New_B'Length;
            Cur.Next := New_B (H)'Move;
            New_B (H) := Cur'Move;
            Cur := Rest'Move;
         end loop;
      end loop;
   end Resize;

   --  Reverse a list by moves

   procedure Reverse_List (L : in out null or Node) is
      Result, Cur : null or Node;
   begin
      Cur := L'Move;
      while Cur /= null loop
         L := Cur.Next'Move;
         Cur.Next := Result'Move;
         Result := Cur'Move;
         Cur := L'Move;
      end loop;
      L := Result'Move;
   end Reverse_List;

   Keys : constant := 200;
   OK   : Boolean := True;

begin
   declare
      Small : Backbone (0 .. 6);
      Large : Backbone (1 .. 61);
   begin
      for K in 1 .. Keys loop
         Insert (Small, K);
      end loop;

      Put_Line ("count" & Count (Small)'Image & " live" & Live'Image
                & " copies" & Adj_Count'Image);

      Resize (Small, Large);

      for K in 1 .. Keys loop
         OK := OK and then Find (Large, K);
      end loop;

      Put_Line ("resized" & Count (Large)'Image & " old" & Count (Small)'Image
                & " live" & Live'Image & " copies" & Adj_Count'Image
                & " found " & OK'Image);

      --  Every list of the backbone reversed in place

      for I in Large'Range loop
         Reverse_List (Large (I));
      end loop;

      Put_Line ("reversed" & Count (Large)'Image & " live" & Live'Image
                & " copies" & Adj_Count'Image);
   end;

   Put_Line ("live" & Live'Image & " errors" & Errors'Image);
end Opt_Move_Hash;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: count 200 live 200 copies 0
--  OUTPUT: resized 200 old 0 live 200 copies 0 found TRUE
--  OUTPUT: reversed 200 live 200 copies 0
--  OUTPUT: live 0 errors 0
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: count 200 live 200 copies 0
--  OUTPUT: resized 200 old 0 live 200 copies 0 found TRUE
--  OUTPUT: reversed 200 live 200 copies 0
--  OUTPUT: live 0 errors 0
--  TEST: run -gnatX0 -gnatp
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: count 200 live 200 copies 0
--  OUTPUT: resized 200 old 0 live 200 copies 0 found TRUE
--  OUTPUT: reversed 200 live 200 copies 0
--  OUTPUT: live 0 errors 0
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  EXPECT-LINE: rejected: 0
