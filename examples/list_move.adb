pragma Extensions_Allowed (All_Extensions);
with Ada.Text_IO; use Ada.Text_IO;

procedure List_Move is

   type List is record
      Val  : Integer;
      Next : null or List;
   end record;

   procedure Prepend (L : in out null or List; V : Integer) is
   begin
      L := (Val => V, Next => L'Move);        --  no copy of the tail
   end Prepend;

   procedure Reverse_List (L : in out null or List) is
      Result : null or List;
      Rest   : null or List := L'Move;
   begin
      while Rest /= null loop
         declare
            Tail : null or List := Rest.Next'Move;
         begin
            Rest.Next := Result'Move;
            Result := Rest'Move;
            Rest := Tail'Move;
         end;
      end loop;
      L := Result'Move;
   end Reverse_List;

   procedure Print (L : null or List) is
   begin
      if L /= null then
         Put (L.Val'Image);
         Print (L.Next);
      end if;
   end Print;

   L : null or List;
begin
   for I in 1 .. 8 loop
      Prepend (L, I);
   end loop;
   Print (L); New_Line;
   Reverse_List (L);
   Print (L); New_Line;
end List_Move;
