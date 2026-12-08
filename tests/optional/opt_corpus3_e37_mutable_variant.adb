--  Review 8 corpus program (tools/review8/c/src/e37_mutable_variant.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Mutable discriminated records (defaulted discriminants) whose variant
--  parts contain optional components: a document model where an item
--  can change kind by whole-record assignment; components passed as
--  parameters; arrays of mutable records; an optional list of mutable
--  records; constrained objects of the same type.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E37_Mutable_Variant is

   type Kind is (Empty, Text, Group, Image);

   type Attr is record
      Key   : Character;
      Value : Integer;
      Next  : null or Attr;
   end record;

   subtype Attrs is null or Attr;

   type Member is record
      Ref  : Natural;
      Next : null or Member;
   end record;

   subtype Members is null or Member;

   type Pixel_Block is record
      Data : String (1 .. 4);
   end record;

   type Item (K : Kind := Empty) is record
      Id    : Natural := 0;
      Props : Attrs;                       --  outside the variant part
      case K is
         when Empty =>
            null;
         when Text =>
            Len   : Natural := 0;
            Notes : Attrs;                 --  optional in a variant
         when Group =>
            List  : Members;               --  optional list in a variant
         when Image =>
            W, H  : Positive := 1;
            Thumb : null or Pixel_Block;
      end case;
   end record;

   --  operations on the optional parts

   procedure Set (L : in out Attrs; Key : Character; Value : Integer) is
   begin
      if L = null then
         L := Attr'(Key, Value, null);
      elsif L.Key = Key then
         L.Value := Value;
      else
         Set (L.Next, Key, Value);
      end if;
   end Set;

   function Get (L : Attrs; Key : Character; Default : Integer := 0) return Integer is
     (if L = null then Default
      elsif L.Key = Key then L.Value
      else Get (L.Next, Key, Default));

   function Count (L : Attrs) return Natural is
     (if L = null then 0 else 1 + Count (L.Next));

   function Count (L : Members) return Natural is
     (if L = null then 0 else 1 + Count (L.Next));

   procedure Add_Member (L : in out Members; Ref : Natural) is
   begin
      L := Member'(Ref, L);
   end Add_Member;

   function Image_Of (L : Attrs) return String is
     (if L = null then ""
      else " " & L.Key & "=" & L.Value'Image & Image_Of (L.Next));

   function Image_Of (L : Members) return String is
     (if L = null then "" else L.Ref'Image & Image_Of (L.Next));

   procedure Show (X : Item) is
   begin
      Put (X.K'Image & " #" & X.Id'Image & " props[" & Image_Of (X.Props) & " ]");
      case X.K is
         when Empty => null;
         when Text  => Put (" len" & X.Len'Image & " notes[" & Image_Of (X.Notes) & " ]");
         when Group => Put (" members[" & Image_Of (X.List) & " ]");
         when Image =>
            Put (" " & X.W'Image & "x" & X.H'Image & " thumb "
                 & (if X.Thumb = null then "none" else X.Thumb.Data));
      end case;
      New_Line;
   end Show;

   --  a list of items (mutable records inside optional nodes)

   type Item_Node is record
      Value : Item;
      Next  : null or Item_Node;
   end record;

   subtype Item_List is null or Item_Node;

   procedure Push (L : in out Item_List; X : Item) is
   begin
      L := Item_Node'(Value => X, Next => L);
   end Push;

   --  convert every Text item of a list into a Group referencing its id

   procedure Groupify (L : in out Item_List) is
   begin
      if L = null then
         return;
      end if;
      if L.Value.K = Text then
         declare
            Old : constant Item := L.Value;
            G   : Item (Group);
         begin
            G.Id := Old.Id + 100;
            G.Props := Old.Props;
            Add_Member (G.List, Old.Id);
            L.Value := G;            --  discriminant change in a node
         end;
      end if;
      Groupify (L.Next);
   end Groupify;

   Doc : array (1 .. 5) of Item;
   Fixed_Text : Item (Text);
   Lst : Item_List;
begin
   Doc (1) := (K => Text, Id => 1, Props => null, Len => 5, Notes => null);
   Doc (2) := (K => Group, Id => 2, Props => null, List => null);
   Doc (3) := (K => Image, Id => 3, Props => null, W => 4, H => 3,
               Thumb => Pixel_Block'(Data => "abcd"));
   Doc (4) := (K => Empty, Id => 4, Props => null);

   --  parts of array elements passed as in out parameters
   Set (Doc (1).Props, 'c', 7);
   Set (Doc (1).Props, 'f', 12);
   --  W5 (both modes): Set (Doc (1).Notes, 'n', 1) is rejected; go
   --  through a copy of the variant component
   declare
      N : Attrs := Doc (1).Notes;
   begin
      Set (N, 'n', 1);
      Doc (1).Notes := N;
   end;
   Set (Doc (2).Props, 'c', 3);
   declare
      M : Members := Doc (2).List;   --  W5 workaround
   begin
      Add_Member (M, 1);
      Add_Member (M, 3);
      Doc (2).List := M;
   end;
   Set (Doc (3).Props, 'z', 2);
   for X of Doc loop
      Show (X);
   end loop;

   --  change kinds by whole-record assignment
   Doc (4) := Doc (1);
   Doc (4).Id := 40;
   declare
      N : Attrs := Doc (4).Notes;    --  W5 workaround
   begin
      Set (N, 'n', 99);
      Doc (4).Notes := N;
   end;
   Doc (1) := (K => Image, Id => 1, Props => Doc (1).Props, W => 2, H => 2, Thumb => null);
   Doc (5) := Doc (2);
   Doc (2) := (K => Empty, Id => 2, Props => null);
   Put_Line ("after kind changes:");
   for X of Doc loop
      Show (X);
   end loop;
   declare
      --  W5 also rejects these "in" actuals of expression functions
      N4 : constant Attrs := Doc (4).Notes;
      M5 : constant Members := Doc (5).List;
   begin
      Put_Line ("note n of 4:" & Get (N4, 'n')'Image
                & " members of 5:" & Count (M5)'Image);
   end;

   --  a constrained object of the same type, parts passed by reference
   Fixed_Text.Id := 9;
   Set (Fixed_Text.Notes, 'a', 1);
   Set (Fixed_Text.Notes, 'b', 2);
   Set (Fixed_Text.Props, 'p', 5);
   Show (Fixed_Text);
   Doc (2) := Fixed_Text;
   Show (Doc (2));

   --  swap two mutable elements of different kinds through a temporary
   declare
      Tmp : constant Item := Doc (3);
   begin
      Doc (3) := Doc (5);
      Doc (5) := Tmp;
   end;
   Show (Doc (3));
   Show (Doc (5));

   --  list of items, discriminant changes inside list nodes
   for I in Doc'Range loop
      Push (Lst, Doc (I));
   end loop;
   Groupify (Lst);
   declare
      Cur : Item_List := Lst;
      Total_Props : Natural := 0;
   begin
      while Cur /= null loop
         Show (Cur.Value);
         Total_Props := Total_Props + Count (Cur.Value.Props);
         Cur := Cur.Next;
      end loop;
      Put_Line ("total props" & Total_Props'Image);
   end;

   --  a mutable local reassigned in a loop through all kinds
   declare
      X : Item;
   begin
      for K in Kind loop
         case K is
            when Empty => X := (K => Empty, Id => 0, Props => null);
            when Text  => X := (K => Text, Id => 1, Props => X.Props, Len => 3, Notes => null);
            when Group => X := (K => Group, Id => 2, Props => X.Props, List => null);
            when Image => X := (K => Image, Id => 3, Props => X.Props, W => 1, H => 1, Thumb => null);
         end case;
         Set (X.Props, Character'Val (Character'Pos ('a') + Kind'Pos (K)), Kind'Pos (K));
         Show (X);
      end loop;
   end;
end Opt_Corpus3_E37_Mutable_Variant;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: TEXT # 1 props[ c= 7 f= 12 ] len 5 notes[ n= 1 ]
--  OUTPUT: GROUP # 2 props[ c= 3 ] members[ 3 1 ]
--  OUTPUT: IMAGE # 3 props[ z= 2 ]  4x 3 thumb abcd
--  OUTPUT: EMPTY # 4 props[ ]
--  OUTPUT: EMPTY # 0 props[ ]
--  OUTPUT: after kind changes:
--  OUTPUT: IMAGE # 1 props[ c= 7 f= 12 ]  2x 2 thumb none
--  OUTPUT: EMPTY # 2 props[ ]
--  OUTPUT: IMAGE # 3 props[ z= 2 ]  4x 3 thumb abcd
--  OUTPUT: TEXT # 40 props[ c= 7 f= 12 ] len 5 notes[ n= 99 ]
--  OUTPUT: GROUP # 2 props[ c= 3 ] members[ 3 1 ]
--  OUTPUT: note n of 4: 99 members of 5: 2
--  OUTPUT: TEXT # 9 props[ p= 5 ] len 0 notes[ a= 1 b= 2 ]
--  OUTPUT: TEXT # 9 props[ p= 5 ] len 0 notes[ a= 1 b= 2 ]
--  OUTPUT: GROUP # 2 props[ c= 3 ] members[ 3 1 ]
--  OUTPUT: IMAGE # 3 props[ z= 2 ]  4x 3 thumb abcd
--  OUTPUT: IMAGE # 3 props[ z= 2 ]  4x 3 thumb abcd
--  OUTPUT: GROUP # 140 props[ c= 7 f= 12 ] members[ 40 ]
--  OUTPUT: GROUP # 2 props[ c= 3 ] members[ 3 1 ]
--  OUTPUT: GROUP # 109 props[ p= 5 ] members[ 9 ]
--  OUTPUT: IMAGE # 1 props[ c= 7 f= 12 ]  2x 2 thumb none
--  OUTPUT: total props 7
--  OUTPUT: EMPTY # 0 props[ a= 0 ]
--  OUTPUT: TEXT # 1 props[ a= 0 b= 1 ] len 3 notes[ ]
--  OUTPUT: GROUP # 2 props[ a= 0 b= 1 c= 2 ] members[ ]
--  OUTPUT: IMAGE # 3 props[ a= 0 b= 1 c= 2 d= 3 ]  1x 1 thumb none

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: TEXT # 1 props[ c= 7 f= 12 ] len 5 notes[ n= 1 ]
--  OUTPUT: GROUP # 2 props[ c= 3 ] members[ 3 1 ]
--  OUTPUT: IMAGE # 3 props[ z= 2 ]  4x 3 thumb abcd
--  OUTPUT: EMPTY # 4 props[ ]
--  OUTPUT: EMPTY # 0 props[ ]
--  OUTPUT: after kind changes:
--  OUTPUT: IMAGE # 1 props[ c= 7 f= 12 ]  2x 2 thumb none
--  OUTPUT: EMPTY # 2 props[ ]
--  OUTPUT: IMAGE # 3 props[ z= 2 ]  4x 3 thumb abcd
--  OUTPUT: TEXT # 40 props[ c= 7 f= 12 ] len 5 notes[ n= 99 ]
--  OUTPUT: GROUP # 2 props[ c= 3 ] members[ 3 1 ]
--  OUTPUT: note n of 4: 99 members of 5: 2
--  OUTPUT: TEXT # 9 props[ p= 5 ] len 0 notes[ a= 1 b= 2 ]
--  OUTPUT: TEXT # 9 props[ p= 5 ] len 0 notes[ a= 1 b= 2 ]
--  OUTPUT: GROUP # 2 props[ c= 3 ] members[ 3 1 ]
--  OUTPUT: IMAGE # 3 props[ z= 2 ]  4x 3 thumb abcd
--  OUTPUT: IMAGE # 3 props[ z= 2 ]  4x 3 thumb abcd
--  OUTPUT: GROUP # 140 props[ c= 7 f= 12 ] members[ 40 ]
--  OUTPUT: GROUP # 2 props[ c= 3 ] members[ 3 1 ]
--  OUTPUT: GROUP # 109 props[ p= 5 ] members[ 9 ]
--  OUTPUT: IMAGE # 1 props[ c= 7 f= 12 ]  2x 2 thumb none
--  OUTPUT: total props 7
--  OUTPUT: EMPTY # 0 props[ a= 0 ]
--  OUTPUT: TEXT # 1 props[ a= 0 b= 1 ] len 3 notes[ ]
--  OUTPUT: GROUP # 2 props[ a= 0 b= 1 c= 2 ] members[ ]
--  OUTPUT: IMAGE # 3 props[ a= 0 b= 1 c= 2 d= 3 ]  1x 1 thumb none
