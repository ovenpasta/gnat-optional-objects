pragma Extensions_Allowed (All_Extensions);
with Ada.Text_IO; use Ada.Text_IO;

procedure Words is

   type Entry_Rec is record
      Word  : null or String;
      Count : Natural := 0;
      Next  : null or Entry_Rec;
   end record;

   procedure Add (L : in out null or Entry_Rec; W : String) is
   begin
      if L = null then
         L := (Word => W, Count => 1, Next => null);
      elsif L.Word = W then
         L.Count := L.Count + 1;
      else
         Add (L.Next, W);
      end if;
   end Add;

   procedure Print (L : null or Entry_Rec) is
   begin
      if L /= null then
         Put_Line (L.Word & " x" & L.Count'Image);
         Print (L.Next);
      end if;
   end Print;

   Text  : constant String := "the quick fox and the lazy dog and the cat";
   List  : null or Entry_Rec;
   First : Positive := Text'First;
begin
   for I in Text'Range loop
      if Text (I) = ' ' or else I = Text'Last then
         Add (List, Text (First .. (if Text (I) = ' ' then I - 1 else I)));
         First := I + 1;
      end if;
   end loop;
   Print (List);
end Words;
