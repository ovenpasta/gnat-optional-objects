--  Review 8 corpus program (tools/review8/c/src/e24_xml.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  An XML-like element tree: each element has a fixed-size name, an
--  optional attribute list, optional text, an optional first child and an
--  optional next sibling. Queries (find by path, count by name, collect
--  attribute values), edits (set/remove attribute, append child, remove
--  all elements with a name, rename, move a subtree), and serialisation.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E24_Xml is

   subtype Name is String (1 .. 6);

   type Attr is record
      Key   : Name;
      Value : Integer;
      Next  : null or Attr;
   end record;
   subtype Attrs is null or Attr;

   type Text_Rec is record
      S   : String (1 .. 8);
      Len : Natural;
   end record;

   type Element is record
      Tag     : Name;
      Atts    : Attrs;
      Text    : null or Text_Rec;
      Child   : null or Element;
      Sibling : null or Element;
   end record;
   subtype Node is null or Element;

   function N (S : String) return Name is
      R : Name := (others => ' ');
   begin
      R (1 .. S'Length) := S;
      return R;
   end N;

   function Trim (S : Name) return String is
   begin
      for I in reverse S'Range loop
         if S (I) /= ' ' then
            return S (1 .. I);
         end if;
      end loop;
      return "";
   end Trim;

   function T (S : String) return Text_Rec is
      R : Text_Rec := (S => (others => ' '), Len => S'Length);
   begin
      R.S (1 .. S'Length) := S;
      return R;
   end T;

   function Elem (Tag : String) return Element is
     (Tag => N (Tag), Atts => null, Text => null, Child => null,
      Sibling => null);

   procedure Set_Attr (A : in out Attrs; K : Name; V : Integer) is
   begin
      if A = null then
         A := Attr'(Key => K, Value => V, Next => null);
      elsif A.Key = K then
         A.Value := V;
      else
         Set_Attr (A.Next, K, V);
      end if;
   end Set_Attr;

   procedure Remove_Attr (A : in out Attrs; K : Name) is
   begin
      if A = null then
         return;
      elsif A.Key = K then
         A := A.Next;
      else
         Remove_Attr (A.Next, K);
      end if;
   end Remove_Attr;

   function Get_Attr (A : Attrs; K : Name; Default : Integer := -1)
     return Integer
   is
     (if A = null then Default
      elsif A.Key = K then A.Value
      else Get_Attr (A.Next, K, Default));

   procedure Append_Child (Parent : in out Element; C : Element) is
      procedure Append_Sibling (S : in out Node) is
      begin
         if S = null then
            S := C;
         else
            Append_Sibling (S.Sibling);
         end if;
      end Append_Sibling;
   begin
      Append_Sibling (Parent.Child);
   end Append_Child;

   function Count (E : Node; Tag : Name) return Natural is
     (if E = null then 0
      else Boolean'Pos (E.Tag = Tag) + Count (E.Child, Tag) +
           Count (E.Sibling, Tag));

   function Size (E : Node) return Natural is
     (if E = null then 0 else 1 + Size (E.Child) + Size (E.Sibling));

   --  remove all elements with the given tag (with their subtrees)
   procedure Remove_All (E : in out Node; Tag : Name) is
   begin
      while E /= null and then E.Tag = Tag loop
         E := E.Sibling;
      end loop;
      if E /= null then
         Remove_All (E.Child, Tag);
         Remove_All (E.Sibling, Tag);
      end if;
   end Remove_All;

   procedure Rename (E : in out Node; From, To : Name) is
   begin
      if E /= null then
         if E.Tag = From then
            E.Tag := To;
         end if;
         Rename (E.Child, From, To);
         Rename (E.Sibling, From, To);
      end if;
   end Rename;

   --  find the first child of E (among its children) with a tag
   function Find_Child (E : Element; Tag : Name) return Node is
      Cur : Node := E.Child;
   begin
      while Cur /= null loop
         if Cur.Tag = Tag then
            Cur.Sibling := null;
            return Cur;
         end if;
         Cur := Cur.Sibling;
      end loop;
      return null;
   end Find_Child;

   --  add an attribute to every element on a path a/b/c (first matches)
   procedure Mark_Path (E : in out Node; Path : String; K : Name; V : Integer)
   is
      Slash : Natural := 0;
   begin
      for I in Path'Range loop
         if Path (I) = '/' then
            Slash := I;
            exit;
         end if;
      end loop;
      declare
         Head : constant Name :=
           N (if Slash = 0 then Path else Path (Path'First .. Slash - 1));
         Cur  : Node renames E;
      begin
         if Cur = null then
            return;
         elsif Cur.Tag = Head then
            Set_Attr (Cur.Atts, K, V);
            if Slash /= 0 then
               Mark_Path (Cur.Child, Path (Slash + 1 .. Path'Last), K, V);
            end if;
         else
            Mark_Path (Cur.Sibling, Path, K, V);
         end if;
      end;
   end Mark_Path;

   function Sum_Attr (E : Node; K : Name) return Integer is
     (if E = null then 0
      else Get_Attr (E.Atts, K, 0) + Sum_Attr (E.Child, K) +
           Sum_Attr (E.Sibling, K));

   procedure Serialize (E : Node; Depth : Natural := 0) is
      A : Attrs;
   begin
      if E = null then
         return;
      end if;
      Put ((1 .. 2 * Depth => ' ') & "<" & Trim (E.Tag));
      A := E.Atts;
      while A /= null loop
         Put (" " & Trim (A.Key) & "=" & A.Value'Image);
         A := A.Next;
      end loop;
      if E.Child = null and then E.Text = null then
         Put_Line ("/>");
      else
         Put (">");
         if E.Text /= null then
            Put (E.Text.S (1 .. E.Text.Len));
         end if;
         if E.Child /= null then
            New_Line;
            Serialize (E.Child, Depth + 1);
            Put ((1 .. 2 * Depth => ' '));
         end if;
         Put_Line ("</" & Trim (E.Tag) & ">");
      end if;
      Serialize (E.Sibling, Depth);
   end Serialize;

   Doc : Node := Elem ("lib");
begin
   for I in 1 .. 3 loop
      declare
         Shelf : Element := Elem ("shelf");
      begin
         Set_Attr (Shelf.Atts, N ("no"), I);
         for J in 1 .. I + 1 loop
            declare
               B : Element := Elem ("book");
            begin
               Set_Attr (B.Atts, N ("id"), I * 100 + J);
               Set_Attr (B.Atts, N ("pages"), 50 * J);
               if J mod 2 = 0 then
                  B.Text := T ("title" & Character'Val (48 + J));
               end if;
               if J = 3 then
                  Append_Child (B, Elem ("note"));
               end if;
               Append_Child (Shelf, B);
            end;
         end loop;
         Append_Child (Doc, Shelf);
      end;
   end loop;
   Append_Child (Doc, Elem ("index"));
   Serialize (Doc);
   Put_Line ("size" & Size (Doc)'Image & " books" &
             Count (Doc, N ("book"))'Image & " pages" &
             Sum_Attr (Doc, N ("pages"))'Image);

   Mark_Path (Doc, "lib/shelf/book", N ("seen"), 1);
   Mark_Path (Doc.Child.Sibling, "shelf/book", N ("seen"), 2);
   Put_Line ("seen sum" & Sum_Attr (Doc, N ("seen"))'Image);

   declare
      S2 : constant Node := Find_Child (Doc, N ("shelf"));
   begin
      Put_Line ("first shelf books" & Count (S2, N ("book"))'Image &
                " no" & Get_Attr (S2.Atts, N ("no"))'Image);
   end;

   Remove_All (Doc, N ("note"));
   Rename (Doc, N ("book"), N ("item"));
   Remove_Attr (Doc.Child.Child.Atts, N ("pages"));
   Remove_Attr (Doc.Child.Child.Atts, N ("absent"));
   --  move the last shelf to the front
   declare
      Third : Node := Doc.Child.Sibling.Sibling;
      Rest  : Node := Doc.Child;
   begin
      Rest.Sibling.Sibling := Third.Sibling;   --  keep the index
      Third.Sibling := Rest;
      Doc.Child := Third;
   end;
   Serialize (Doc);
   Put_Line ("size" & Size (Doc)'Image & " items" &
             Count (Doc, N ("item"))'Image & " notes" &
             Count (Doc, N ("note"))'Image);
   Remove_All (Doc.Child, N ("shelf"));
   Serialize (Doc);
end Opt_Corpus3_E24_Xml;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: <lib>
--  OUTPUT:   <shelf no= 1>
--  OUTPUT:     <book id= 101 pages= 50/>
--  OUTPUT:     <book id= 102 pages= 100>title2</book>
--  OUTPUT:   </shelf>
--  OUTPUT:   <shelf no= 2>
--  OUTPUT:     <book id= 201 pages= 50/>
--  OUTPUT:     <book id= 202 pages= 100>title2</book>
--  OUTPUT:     <book id= 203 pages= 150>
--  OUTPUT:       <note/>
--  OUTPUT:     </book>
--  OUTPUT:   </shelf>
--  OUTPUT:   <shelf no= 3>
--  OUTPUT:     <book id= 301 pages= 50/>
--  OUTPUT:     <book id= 302 pages= 100>title2</book>
--  OUTPUT:     <book id= 303 pages= 150>
--  OUTPUT:       <note/>
--  OUTPUT:     </book>
--  OUTPUT:     <book id= 304 pages= 200>title4</book>
--  OUTPUT:   </shelf>
--  OUTPUT:   <index/>
--  OUTPUT: </lib>
--  OUTPUT: size 16 books 9 pages 950
--  OUTPUT: seen sum 7
--  OUTPUT: first shelf books 2 no 1
--  OUTPUT: <lib seen= 1>
--  OUTPUT:   <shelf no= 3>
--  OUTPUT:     <item id= 301 pages= 50/>
--  OUTPUT:     <item id= 302 pages= 100>title2</item>
--  OUTPUT:     <item id= 303 pages= 150/>
--  OUTPUT:     <item id= 304 pages= 200>title4</item>
--  OUTPUT:   </shelf>
--  OUTPUT:   <shelf no= 1 seen= 1>
--  OUTPUT:     <item id= 101 seen= 1/>
--  OUTPUT:     <item id= 102 pages= 100>title2</item>
--  OUTPUT:   </shelf>
--  OUTPUT:   <shelf no= 2 seen= 2>
--  OUTPUT:     <item id= 201 pages= 50 seen= 2/>
--  OUTPUT:     <item id= 202 pages= 100>title2</item>
--  OUTPUT:     <item id= 203 pages= 150/>
--  OUTPUT:   </shelf>
--  OUTPUT:   <index/>
--  OUTPUT: </lib>
--  OUTPUT: size 14 items 9 notes 0
--  OUTPUT: <lib seen= 1>
--  OUTPUT:   <index/>
--  OUTPUT: </lib>

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: <lib>
--  OUTPUT:   <shelf no= 1>
--  OUTPUT:     <book id= 101 pages= 50/>
--  OUTPUT:     <book id= 102 pages= 100>title2</book>
--  OUTPUT:   </shelf>
--  OUTPUT:   <shelf no= 2>
--  OUTPUT:     <book id= 201 pages= 50/>
--  OUTPUT:     <book id= 202 pages= 100>title2</book>
--  OUTPUT:     <book id= 203 pages= 150>
--  OUTPUT:       <note/>
--  OUTPUT:     </book>
--  OUTPUT:   </shelf>
--  OUTPUT:   <shelf no= 3>
--  OUTPUT:     <book id= 301 pages= 50/>
--  OUTPUT:     <book id= 302 pages= 100>title2</book>
--  OUTPUT:     <book id= 303 pages= 150>
--  OUTPUT:       <note/>
--  OUTPUT:     </book>
--  OUTPUT:     <book id= 304 pages= 200>title4</book>
--  OUTPUT:   </shelf>
--  OUTPUT:   <index/>
--  OUTPUT: </lib>
--  OUTPUT: size 16 books 9 pages 950
--  OUTPUT: seen sum 7
--  OUTPUT: first shelf books 2 no 1
--  OUTPUT: <lib seen= 1>
--  OUTPUT:   <shelf no= 3>
--  OUTPUT:     <item id= 301 pages= 50/>
--  OUTPUT:     <item id= 302 pages= 100>title2</item>
--  OUTPUT:     <item id= 303 pages= 150/>
--  OUTPUT:     <item id= 304 pages= 200>title4</item>
--  OUTPUT:   </shelf>
--  OUTPUT:   <shelf no= 1 seen= 1>
--  OUTPUT:     <item id= 101 seen= 1/>
--  OUTPUT:     <item id= 102 pages= 100>title2</item>
--  OUTPUT:   </shelf>
--  OUTPUT:   <shelf no= 2 seen= 2>
--  OUTPUT:     <item id= 201 pages= 50 seen= 2/>
--  OUTPUT:     <item id= 202 pages= 100>title2</item>
--  OUTPUT:     <item id= 203 pages= 150/>
--  OUTPUT:   </shelf>
--  OUTPUT:   <index/>
--  OUTPUT: </lib>
--  OUTPUT: size 14 items 9 notes 0
--  OUTPUT: <lib seen= 1>
--  OUTPUT:   <index/>
--  OUTPUT: </lib>
