--  Review 4, item 5: an actual of mode in of an elementary type is passed by
--  copy, so it may be a part of an optional object passed as another actual
--  for an in out formal (review4/s/o01.adb, Set (X, X.Count)): its value is
--  read before the call, which may release or replace the optional object.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Nat_By_Copy_In is
   type Node is record
      Count : Integer := 0;
      Name  : String (1 .. 4) := "nnnn";
      Left  : null or Node;
   end record;

   X : null or Node;
   K : Integer := 1;

   procedure Set (T : in out null or Node; V : Integer) is
   begin
      T := null;                                --  releases the old value
      T := Node'(Count => V + 1, Name => "setv", Left => null);
   end Set;

   procedure Set_Left (T : in out Node; V : Integer; C : Character) is
   begin
      T.Left := null;
      T.Left := Node'(Count => V * 10, Name => (others => C), Left => null);
   end Set_Left;

   function Mk return Node is
     (Count => 5, Name => "mk  ",
      Left => Node'(Count => 7, Name => "left", Left => null));
begin
   X := Mk;
   Set (X, X.Count);
   Put_Line (X.Count'Image & " " & X.Name);
   X := Mk;
   Set (X, X.Left.Count);
   Put_Line (X.Count'Image);
   X := Mk;
   Set (X, (if K = 1 then X.Left.Count else 0));
   Put_Line (X.Count'Image);
   X := Mk;
   Set_Left (X, X.Left.Count, X.Left.Name (2));
   Put_Line (X.Left.Count'Image & " " & X.Left.Name);
   X := null;
end Opt_Nat_By_Copy_In;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  6 setv
--  OUTPUT:  8
--  OUTPUT:  8
--  OUTPUT:  70 eeee

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  6 setv
--  OUTPUT:  8
--  OUTPUT:  8
--  OUTPUT:  70 eeee
