pragma Extensions_Allowed (All_Extensions);
with Ada.Text_IO; use Ada.Text_IO;

procedure Tree_Demo is

   type Tree is record
      Data        : Integer;
      Left, Right : null or Tree;
   end record;

   procedure Insert (T : in out null or Tree; V : Integer) is
   begin
      if T = null then
         T := (Data => V, Left => null, Right => null);
      elsif V < T.Data then
         Insert (T.Left, V);
      else
         Insert (T.Right, V);
      end if;
   end Insert;

   function Count (T : null or Tree) return Natural is
     (if T = null then 0 else 1 + Count (T.Left) + Count (T.Right));

   procedure Print (T : null or Tree) is
   begin
      if T /= null then
         Print (T.Left);
         Put (T.Data'Image);
         Print (T.Right);
      end if;
   end Print;

   type Int_Array is array (Positive range <>) of Integer;
   Ints : constant Int_Array := (50, 30, 70, 20, 40, 60, 80);
   Root : null or Tree;
   Copy : null or Tree;
begin
   for V of Ints loop
      Insert (Root, V);
   end loop;
   Put ("root:"); Print (Root); Put_Line ("  count =" & Count (Root)'Image);

   Copy := Root;                    --  deep copy
   Insert (Copy, 99);
   Root.Left := null;               --  release a subtree
   Root := Root.Right;              --  replace a tree by its own subtree
   Put ("root:"); Print (Root); Put_Line ("  count =" & Count (Root)'Image);
   Put ("copy:"); Print (Copy); Put_Line ("  count =" & Count (Copy)'Image);
   Put_Line ("equal? " & Boolean'Image (Root = Copy));

   begin
      Put_Line (Integer'Image (Root.Left.Left.Left.Data));
   exception
      when Constraint_Error => Put_Line ("null check: Constraint_Error");
   end;
end Tree_Demo;
