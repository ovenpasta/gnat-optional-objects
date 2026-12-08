--  Corpus 2 (tools/review7/c/src/d46_scene.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Scene graph editor with callbacks: parts of a global optional scene are
--  passed by reference to handlers (access-to-procedure and a generic
--  formal procedure) that, while the reference is in use, legitimately
--  modify OTHER parts of the scene: scalars in the same node, sibling
--  subtrees, children BELOW the referenced part, unrelated optionals, and
--  copies. None of them releases the block that holds the referenced part
--  or any block enclosing it.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D46_Scene is

   type Transform is record
      DX, DY : Integer := 0;
      Scale  : Positive := 1;
   end record;

   type Shape is record
      Name     : String (1 .. 6);
      Xf       : Transform;
      Visible  : Boolean := True;
      First_Child, Next_Sibling : null or Shape;
   end record;
   subtype Opt_Shape is null or Shape;

   type Scene is record
      Root      : Opt_Shape;
      Clipboard : Opt_Shape;
      Edits     : Natural := 0;
   end record;

   S       : null or Scene;
   History : Opt_Shape;     --  unrelated optional

   function Count (T : Opt_Shape) return Natural is
     (if T = null then 0 else 1 + Count (T.First_Child) + Count (T.Next_Sibling));

   function Leaf (N : String; DX : Integer := 0) return Shape is
     (Shape'(Name => N, Xf => (DX => DX, others => <>), others => <>));

   procedure Build is
   begin
      S := Scene'(Root => null, Clipboard => null, Edits => 0);
      S.Root := Leaf ("root  ");
      S.Root.First_Child := Leaf ("body  ", 1);
      S.Root.First_Child.Next_Sibling := Leaf ("wheel1", 2);
      S.Root.First_Child.Next_Sibling.Next_Sibling := Leaf ("wheel2", 3);
      S.Root.First_Child.First_Child := Leaf ("door  ", 4);
      S.Root.First_Child.First_Child.Next_Sibling := Leaf ("window", 5);
   end Build;

   --  handlers ---------------------------------------------------------

   --  scalar writes in the same node and the scene record
   procedure Nudge (X : in out Transform) is
   begin
      X.DX := X.DX + 10;
      S.Edits := S.Edits + 1;
      S.Root.First_Child.Visible := False;
   end Nudge;

   --  replaces the sibling list of body (not the body node itself)
   procedure Drop_Wheels (X : in out Transform) is
   begin
      S.Root.First_Child.Next_Sibling := null;
      X.Scale := 2;
   end Drop_Wheels;

   --  replaces the children of the referenced node (below the part)
   procedure Regrow (X : in out Transform) is
   begin
      S.Root.First_Child.First_Child := Leaf ("hatch ", 9);
      X.DY := X.DY + 1;
   end Regrow;

   --  fills the clipboard (sibling of Root) with a copy of the subtree
   procedure Copy_Body (Name : String) is
   begin
      S.Clipboard := S.Root.First_Child;
      History := Leaf (Name);
      S.Edits := S.Edits + Name'Length;
   end Copy_Body;

   procedure Apply (T : in out Opt_Shape;
                    H : not null access procedure (X : in out Transform)) is
   begin
      H (T.Xf);
   end Apply;

   generic
      with procedure Visit (Sh : in out Shape);
   procedure For_Each (T : in out Opt_Shape);
   procedure For_Each (T : in out Opt_Shape) is
   begin
      if T /= null then
         Visit (T);
         For_Each (T.First_Child);
         For_Each (T.Next_Sibling);
      end if;
   end For_Each;

   procedure Show_Visit (Sh : in out Shape) is
   begin
      Put (" " & Sh.Name & "(" & Sh.Xf.DX'Image & "," & Sh.Xf.DY'Image
           & " x" & Sh.Xf.Scale'Image & (if Sh.Visible then "" else " hidden") & ")");
   end Show_Visit;

   --  a visitor that edits the CHILDREN of the visited node (they are
   --  visited afterwards, with fresh references)
   procedure Prune_Hidden (Sh : in out Shape) is
   begin
      if not Sh.Visible then
         Sh.First_Child := null;
         Sh.Visible := True;
      end if;
   end Prune_Hidden;

   procedure Show_All is new For_Each (Show_Visit);
   procedure Prune_All is new For_Each (Prune_Hidden);

   procedure Show (Title : String) is
   begin
      Put (Title & ":");
      Show_All (S.Root);
      Put_Line ("  edits" & S.Edits'Image & " count" & Count (S.Root)'Image);
   end Show;

begin
   Build;
   Show ("built");
   Nudge (S.Root.First_Child.Xf);
   Show ("nudged");
   Drop_Wheels (S.Root.First_Child.Xf);
   Show ("no wheels");
   Regrow (S.Root.First_Child.Xf);
   Show ("regrown");
   Copy_Body (S.Root.First_Child.Name);
   Put_Line ("clipboard count" & Count (S.Clipboard)'Image & " history "
             & History.Name);
   Apply (S.Root.First_Child, Nudge'Access);
   Apply (S.Root, Regrow'Access);
   Show ("applied");
   Prune_All (S.Root);
   Show ("pruned");
   --  for-of over a component array while siblings change
   declare
      type Coords is array (1 .. 3) of Integer;
      type Path is record
         Pts  : Coords := (1, 2, 3);
         Tail : null or Path;
      end record;
      P : null or Path := Path'(Tail => Path'(others => <>), others => <>);
      Sum : Integer := 0;
   begin
      for C of P.Pts loop
         C := C * 2;
         P.Tail := Path'(Pts => (C, C, C), Tail => null);  --  below/beside
         S.Clipboard := null;                              --  unrelated
         Sum := Sum + C + P.Tail.Pts (1);
      end loop;
      Put_Line ("path sum" & Sum'Image & " tail" & P.Tail.Pts (3)'Image);
   end;
   S.Root.First_Child := S.Clipboard;   --  null now
   Show ("final");
end Opt_Corpus2_D46_Scene;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: built: root  ( 0, 0 x 1) body  ( 1, 0 x 1) door  ( 4, 0 x 1) window( 5, 0 x 1) wheel1( 2, 0 x 1) wheel2( 3, 0 x 1)  edits 0 count 6
--  OUTPUT: nudged: root  ( 0, 0 x 1) body  ( 11, 0 x 1 hidden) door  ( 4, 0 x 1) window( 5, 0 x 1) wheel1( 2, 0 x 1) wheel2( 3, 0 x 1)  edits 1 count 6
--  OUTPUT: no wheels: root  ( 0, 0 x 1) body  ( 11, 0 x 2 hidden) door  ( 4, 0 x 1) window( 5, 0 x 1)  edits 1 count 4
--  OUTPUT: regrown: root  ( 0, 0 x 1) body  ( 11, 1 x 2 hidden) hatch ( 9, 0 x 1)  edits 1 count 3
--  OUTPUT: clipboard count 2 history body  
--  OUTPUT: applied: root  ( 0, 1 x 1) body  ( 21, 1 x 2 hidden) hatch ( 9, 0 x 1)  edits 8 count 3
--  OUTPUT: pruned: root  ( 0, 1 x 1) body  ( 21, 1 x 2)  edits 8 count 2
--  OUTPUT: path sum 24 tail 6
--  OUTPUT: final: root  ( 0, 1 x 1)  edits 8 count 1

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: built: root  ( 0, 0 x 1) body  ( 1, 0 x 1) door  ( 4, 0 x 1) window( 5, 0 x 1) wheel1( 2, 0 x 1) wheel2( 3, 0 x 1)  edits 0 count 6
--  OUTPUT: nudged: root  ( 0, 0 x 1) body  ( 11, 0 x 1 hidden) door  ( 4, 0 x 1) window( 5, 0 x 1) wheel1( 2, 0 x 1) wheel2( 3, 0 x 1)  edits 1 count 6
--  OUTPUT: no wheels: root  ( 0, 0 x 1) body  ( 11, 0 x 2 hidden) door  ( 4, 0 x 1) window( 5, 0 x 1)  edits 1 count 4
--  OUTPUT: regrown: root  ( 0, 0 x 1) body  ( 11, 1 x 2 hidden) hatch ( 9, 0 x 1)  edits 1 count 3
--  OUTPUT: clipboard count 2 history body  
--  OUTPUT: applied: root  ( 0, 1 x 1) body  ( 21, 1 x 2 hidden) hatch ( 9, 0 x 1)  edits 8 count 3
--  OUTPUT: pruned: root  ( 0, 1 x 1) body  ( 21, 1 x 2)  edits 8 count 2
--  OUTPUT: path sum 24 tail 6
--  OUTPUT: final: root  ( 0, 1 x 1)  edits 8 count 1

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: built: root  ( 0, 0 x 1) body  ( 1, 0 x 1) door  ( 4, 0 x 1) window( 5, 0 x 1) wheel1( 2, 0 x 1) wheel2( 3, 0 x 1)  edits 0 count 6
--  OUTPUT: nudged: root  ( 0, 0 x 1) body  ( 11, 0 x 1 hidden) door  ( 4, 0 x 1) window( 5, 0 x 1) wheel1( 2, 0 x 1) wheel2( 3, 0 x 1)  edits 1 count 6
--  OUTPUT: no wheels: root  ( 0, 0 x 1) body  ( 11, 0 x 2 hidden) door  ( 4, 0 x 1) window( 5, 0 x 1)  edits 1 count 4
--  OUTPUT: regrown: root  ( 0, 0 x 1) body  ( 11, 1 x 2 hidden) hatch ( 9, 0 x 1)  edits 1 count 3
--  OUTPUT: clipboard count 2 history body  
--  OUTPUT: applied: root  ( 0, 1 x 1) body  ( 21, 1 x 2 hidden) hatch ( 9, 0 x 1)  edits 8 count 3
--  OUTPUT: pruned: root  ( 0, 1 x 1) body  ( 21, 1 x 2)  edits 8 count 2
--  OUTPUT: path sum 24 tail 6
--  OUTPUT: final: root  ( 0, 1 x 1)  edits 8 count 1

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: built: root  ( 0, 0 x 1) body  ( 1, 0 x 1) door  ( 4, 0 x 1) window( 5, 0 x 1) wheel1( 2, 0 x 1) wheel2( 3, 0 x 1)  edits 0 count 6
--  OUTPUT: nudged: root  ( 0, 0 x 1) body  ( 11, 0 x 1 hidden) door  ( 4, 0 x 1) window( 5, 0 x 1) wheel1( 2, 0 x 1) wheel2( 3, 0 x 1)  edits 1 count 6
--  OUTPUT: no wheels: root  ( 0, 0 x 1) body  ( 11, 0 x 2 hidden) door  ( 4, 0 x 1) window( 5, 0 x 1)  edits 1 count 4
--  OUTPUT: regrown: root  ( 0, 0 x 1) body  ( 11, 1 x 2 hidden) hatch ( 9, 0 x 1)  edits 1 count 3
--  OUTPUT: clipboard count 2 history body  
--  OUTPUT: applied: root  ( 0, 1 x 1) body  ( 21, 1 x 2 hidden) hatch ( 9, 0 x 1)  edits 8 count 3
--  OUTPUT: pruned: root  ( 0, 1 x 1) body  ( 21, 1 x 2)  edits 8 count 2
--  OUTPUT: path sum 24 tail 6
--  OUTPUT: final: root  ( 0, 1 x 1)  edits 8 count 1
