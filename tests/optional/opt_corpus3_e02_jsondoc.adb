--  Review 8 corpus program (tools/review8/c/src/e02_jsondoc.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  JSON-like document model. A JSON value is `null or Value` (the Ada
--  null is the JSON null); arrays and objects are optional linked lists of
--  elements / members. A small parser reads documents from text; update
--  operations work on paths ("a.b[2].c"): set (creating intermediate
--  nodes), delete, merge patch (RFC 7386 style), in-place numeric scaling,
--  sorting of numeric arrays by swapping items through temporaries,
--  renaming keys; plus deep copy, equality, order-insensitive equivalence,
--  statistics, pretty printing and an undo history of snapshots.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions;

procedure Opt_Corpus3_E02_Jsondoc is

   type Kind is (J_Bool, J_Num, J_Str, J_Arr, J_Obj);

   Max_Str : constant := 16;
   type Str_Buf is record
      Len  : Natural := 0;
      Text : String (1 .. Max_Str) := (others => ' ');
   end record;

   function To_Buf (S : String) return Str_Buf is
      R : Str_Buf;
   begin
      R.Len := S'Length;
      R.Text (1 .. S'Length) := S;
      return R;
   end To_Buf;

   function To_Str (B : Str_Buf) return String is (B.Text (1 .. B.Len));

   type Value;

   type Element is record
      Item : null or Value;
      Next : null or Element;
   end record;
   subtype Elem_List is null or Element;

   type Member is record
      Key  : Str_Buf;
      Item : null or Value;
      Next : null or Member;
   end record;
   subtype Member_List is null or Member;

   type Value (K : Kind := J_Num) is record
      case K is
         when J_Bool => B       : Boolean;
         when J_Num  => N       : Integer;
         when J_Str  => S       : Str_Buf;
         when J_Arr  => Elems   : Elem_List;
         when J_Obj  => Members : Member_List;
      end case;
   end record;
   subtype Json is null or Value;

   Parse_Error : exception;
   Path_Error  : exception;

   function Img (I : Integer) return String is
      S : constant String := I'Image;
   begin
      return (if I < 0 then S else S (S'First + 1 .. S'Last));
   end Img;

   ------------------
   -- Constructors --
   ------------------

   function Num (I : Integer) return Json is (Value'(K => J_Num, N => I));
   function Str (S : String) return Json is
     (Value'(K => J_Str, S => To_Buf (S)));
   function Bool (B : Boolean) return Json is (Value'(K => J_Bool, B => B));
   function Empty_Obj return Json is (Value'(K => J_Obj, Members => null));
   function Empty_Arr return Json is (Value'(K => J_Arr, Elems => null));

   ------------
   -- Parser --
   ------------

   Text : String (1 .. 2000);
   Len  : Natural := 0;
   Pos  : Positive := 1;

   procedure Skip is
   begin
      while Pos <= Len and then Text (Pos) in ' ' | ASCII.LF | ASCII.HT loop
         Pos := Pos + 1;
      end loop;
   end Skip;

   function Peek return Character is
   begin
      Skip;
      return (if Pos <= Len then Text (Pos) else ASCII.NUL);
   end Peek;

   procedure Expect (C : Character) is
   begin
      if Peek /= C then
         raise Parse_Error with "expected '" & C & "' at" & Pos'Image;
      end if;
      Pos := Pos + 1;
   end Expect;

   function Parse_String return Str_Buf is
      Start : Positive;
   begin
      Expect ('"');
      Start := Pos;
      while Pos <= Len and then Text (Pos) /= '"' loop
         Pos := Pos + 1;
      end loop;
      if Pos > Len then
         raise Parse_Error with "unterminated string";
      end if;
      Pos := Pos + 1;
      if Pos - 1 - Start > Max_Str then
         raise Parse_Error with "string too long";
      end if;
      return To_Buf (Text (Start .. Pos - 2));
   end Parse_String;

   function Parse_Value return Json;

   function Parse_Elements return Elem_List is
      First : constant Json := Parse_Value;
   begin
      if Peek = ',' then
         Pos := Pos + 1;
         return Element'(Item => First, Next => Parse_Elements);
      end if;
      return Element'(Item => First, Next => null);
   end Parse_Elements;

   function Parse_Members return Member_List is
      Key : constant Str_Buf := Parse_String;
   begin
      Expect (':');
      declare
         V : constant Json := Parse_Value;
      begin
         if Peek = ',' then
            Pos := Pos + 1;
            return Member'(Key => Key, Item => V, Next => Parse_Members);
         end if;
         return Member'(Key => Key, Item => V, Next => null);
      end;
   end Parse_Members;

   function Parse_Value return Json is
      C : constant Character := Peek;
   begin
      case C is
         when '{' =>
            Pos := Pos + 1;
            if Peek = '}' then
               Pos := Pos + 1;
               return Empty_Obj;
            end if;
            declare
               M : constant Member_List := Parse_Members;
            begin
               Expect ('}');
               return Value'(K => J_Obj, Members => M);
            end;
         when '[' =>
            Pos := Pos + 1;
            if Peek = ']' then
               Pos := Pos + 1;
               return Empty_Arr;
            end if;
            declare
               E : constant Elem_List := Parse_Elements;
            begin
               Expect (']');
               return Value'(K => J_Arr, Elems => E);
            end;
         when '"' =>
            return Value'(K => J_Str, S => Parse_String);
         when '-' | '0' .. '9' =>
            declare
               Neg : constant Boolean := C = '-';
               V   : Integer := 0;
            begin
               if Neg then
                  Pos := Pos + 1;
               end if;
               while Pos <= Len and then Text (Pos) in '0' .. '9' loop
                  V := V * 10 + Character'Pos (Text (Pos)) - Character'Pos ('0');
                  Pos := Pos + 1;
               end loop;
               return Num (if Neg then -V else V);
            end;
         when others =>
            if Pos + 3 <= Len and then Text (Pos .. Pos + 3) = "true" then
               Pos := Pos + 4;
               return Bool (True);
            elsif Pos + 4 <= Len and then Text (Pos .. Pos + 4) = "false" then
               Pos := Pos + 5;
               return Bool (False);
            elsif Pos + 3 <= Len and then Text (Pos .. Pos + 3) = "null" then
               Pos := Pos + 4;
               return null;
            end if;
            raise Parse_Error with "unexpected '" & C & "' at" & Pos'Image;
      end case;
   end Parse_Value;

   function Parse (S : String) return Json is
   begin
      Text (1 .. S'Length) := S;
      Len := S'Length;
      Pos := 1;
      return Result : constant Json := Parse_Value do
         if Peek /= ASCII.NUL then
            raise Parse_Error with "trailing text at" & Pos'Image;
         end if;
      end return;
   end Parse;

   ----------------
   -- Serializer --
   ----------------

   function Image (V : Json) return String;

   function Elems_Image (L : Elem_List) return String is
     (if L = null then ""
      elsif L.Next = null then Image (L.Item)
      else Image (L.Item) & "," & Elems_Image (L.Next));

   function Members_Image (L : Member_List) return String is
     (if L = null then ""
      else """" & To_Str (L.Key) & """:" & Image (L.Item)
           & (if L.Next = null then "" else "," & Members_Image (L.Next)));

   function Image (V : Json) return String is
   begin
      if V = null then
         return "null";
      end if;
      case V.K is
         when J_Bool => return (if V.B then "true" else "false");
         when J_Num  => return Img (V.N);
         when J_Str  => return """" & To_Str (V.S) & """";
         when J_Arr  => return "[" & Elems_Image (V.Elems) & "]";
         when J_Obj  => return "{" & Members_Image (V.Members) & "}";
      end case;
   end Image;

   procedure Pretty (V : Json; Indent : Natural := 0) is
      Pad : constant String (1 .. Indent) := (others => ' ');
   begin
      if V = null or else V.K not in J_Arr | J_Obj then
         Put (Image (V));
         return;
      end if;
      if V.K = J_Arr then
         if V.Elems = null then
            Put ("[]");
            return;
         end if;
         Put_Line ("[");
         declare
            E : Elem_List := V.Elems;
         begin
            while E /= null loop
               Put (Pad & "  ");
               Pretty (E.Item, Indent + 2);
               if E.Next /= null then
                  Put (",");
               end if;
               New_Line;
               E := E.Next;
            end loop;
         end;
         Put (Pad & "]");
      else
         if V.Members = null then
            Put ("{}");
            return;
         end if;
         Put_Line ("{");
         declare
            M : Member_List := V.Members;
         begin
            while M /= null loop
               Put (Pad & "  """ & To_Str (M.Key) & """: ");
               Pretty (M.Item, Indent + 2);
               if M.Next /= null then
                  Put (",");
               end if;
               New_Line;
               M := M.Next;
            end loop;
         end;
         Put (Pad & "}");
      end if;
   end Pretty;

   -----------
   -- Paths --
   -----------

   --  A path is a sequence of ".key" or "[index]" segments; the leading
   --  dot may be omitted. Split_Path returns the first segment.

   procedure Split_Path
     (Path : String; Is_Index : out Boolean; Key : out Str_Buf;
      Index : out Natural; Rest_First : out Positive)
   is
      P : Positive := Path'First;
   begin
      Index := 0;
      Key := To_Buf ("");
      if Path (P) = '[' then
         Is_Index := True;
         P := P + 1;
         while P <= Path'Last and then Path (P) in '0' .. '9' loop
            Index := Index * 10 + Character'Pos (Path (P)) - Character'Pos ('0');
            P := P + 1;
         end loop;
         if P > Path'Last or else Path (P) /= ']' then
            raise Path_Error with "bad index in " & Path;
         end if;
         Rest_First := P + 1;
      else
         Is_Index := False;
         if Path (P) = '.' then
            P := P + 1;
         end if;
         declare
            Start : constant Positive := P;
         begin
            while P <= Path'Last and then Path (P) not in '.' | '[' loop
               P := P + 1;
            end loop;
            Key := To_Buf (Path (Start .. P - 1));
         end;
         Rest_First := P;
      end if;
   end Split_Path;

   function Get (V : Json; Path : String) return Json is
      Is_Index : Boolean;
      Key      : Str_Buf;
      Index    : Natural;
      Rest     : Positive;
   begin
      if Path'Length = 0 then
         return V;
      end if;
      Split_Path (Path, Is_Index, Key, Index, Rest);
      if V = null then
         raise Path_Error with "null at " & Path;
      end if;
      if Is_Index then
         if V.K /= J_Arr then
            raise Path_Error with "not an array at " & Path;
         end if;
         declare
            E : Elem_List := V.Elems;
         begin
            for I in 1 .. Index loop
               exit when E = null;
               E := E.Next;
            end loop;
            if E = null then
               raise Path_Error with "index out of range at " & Path;
            end if;
            return Get (E.Item, Path (Rest .. Path'Last));
         end;
      else
         if V.K /= J_Obj then
            raise Path_Error with "not an object at " & Path;
         end if;
         declare
            M : Member_List := V.Members;
         begin
            while M /= null loop
               if M.Key = Key then
                  return Get (M.Item, Path (Rest .. Path'Last));
               end if;
               M := M.Next;
            end loop;
            raise Path_Error with "no member " & To_Str (Key);
         end;
      end if;
   end Get;

   procedure Set (V : in out Json; Path : String; New_V : Json);

   procedure Set_Member
     (L : in out Member_List; Key : Str_Buf; Rest : String; New_V : Json) is
   begin
      if L = null then
         L := Member'(Key => Key, Item => null, Next => null);
         Set (L.Item, Rest, New_V);
      elsif L.Key = Key then
         Set (L.Item, Rest, New_V);
      else
         Set_Member (L.Next, Key, Rest, New_V);
      end if;
   end Set_Member;

   procedure Set_Element
     (L : in out Elem_List; Index : Natural; Rest : String; New_V : Json) is
   begin
      if L = null then
         L := Element'(Item => null, Next => null);
      end if;
      if Index = 0 then
         Set (L.Item, Rest, New_V);
      else
         Set_Element (L.Next, Index - 1, Rest, New_V);
      end if;
   end Set_Element;

   procedure Set (V : in out Json; Path : String; New_V : Json) is
      Is_Index : Boolean;
      Key      : Str_Buf;
      Index    : Natural;
      Rest     : Positive;
   begin
      if Path'Length = 0 then
         V := New_V;
         return;
      end if;
      Split_Path (Path, Is_Index, Key, Index, Rest);
      if Is_Index then
         if V = null or else V.K /= J_Arr then
            V := Empty_Arr;
         end if;
         Set_Element (V.Elems, Index, Path (Rest .. Path'Last), New_V);
      else
         if V = null or else V.K /= J_Obj then
            V := Empty_Obj;
         end if;
         Set_Member (V.Members, Key, Path (Rest .. Path'Last), New_V);
      end if;
   end Set;

   procedure Delete (V : in out Json; Path : String);

   procedure Delete_Member (L : in out Member_List; Key : Str_Buf;
                            Rest : String) is
   begin
      if L = null then
         raise Path_Error with "no member " & To_Str (Key);
      elsif L.Key = Key then
         if Rest'Length = 0 then
            L := L.Next;
         else
            Delete (L.Item, Rest);
         end if;
      else
         Delete_Member (L.Next, Key, Rest);
      end if;
   end Delete_Member;

   procedure Delete_Element (L : in out Elem_List; Index : Natural;
                             Rest : String) is
   begin
      if L = null then
         raise Path_Error with "index out of range";
      elsif Index = 0 then
         if Rest'Length = 0 then
            L := L.Next;
         else
            Delete (L.Item, Rest);
         end if;
      else
         Delete_Element (L.Next, Index - 1, Rest);
      end if;
   end Delete_Element;

   procedure Delete (V : in out Json; Path : String) is
      Is_Index : Boolean;
      Key      : Str_Buf;
      Index    : Natural;
      Rest     : Positive;
   begin
      Split_Path (Path, Is_Index, Key, Index, Rest);
      if V = null then
         raise Path_Error with "null at " & Path;
      elsif Is_Index and then V.K = J_Arr then
         Delete_Element (V.Elems, Index, Path (Rest .. Path'Last));
      elsif not Is_Index and then V.K = J_Obj then
         Delete_Member (V.Members, Key, Path (Rest .. Path'Last));
      else
         raise Path_Error with "wrong kind at " & Path;
      end if;
   end Delete;

   ------------------
   -- Merge patch --
   ------------------

   procedure Merge (Target : in out Json; Patch : Json);

   procedure Merge_Member (L : in out Member_List; Key : Str_Buf;
                           Patch : Json) is
   begin
      if L = null then
         if Patch /= null then
            L := Member'(Key => Key, Item => null, Next => null);
            Merge (L.Item, Patch);
         end if;
      elsif L.Key = Key then
         if Patch = null then
            L := L.Next;
         else
            Merge (L.Item, Patch);
         end if;
      else
         Merge_Member (L.Next, Key, Patch);
      end if;
   end Merge_Member;

   procedure Merge (Target : in out Json; Patch : Json) is
   begin
      if Patch = null or else Patch.K /= J_Obj then
         Target := Patch;
         return;
      end if;
      if Target = null or else Target.K /= J_Obj then
         Target := Empty_Obj;
      end if;
      declare
         P : Member_List := Patch.Members;
      begin
         while P /= null loop
            Merge_Member (Target.Members, P.Key, P.Item);
            P := P.Next;
         end loop;
      end;
   end Merge;

   ---------------------
   -- Bulk operations --
   ---------------------

   procedure Scale (V : in out Json; Factor : Integer);

   procedure Scale_Elems (L : in out Elem_List; Factor : Integer) is
   begin
      if L /= null then
         Scale (L.Item, Factor);
         Scale_Elems (L.Next, Factor);
      end if;
   end Scale_Elems;

   procedure Scale_Members (L : in out Member_List; Factor : Integer) is
   begin
      if L /= null then
         Scale (L.Item, Factor);
         Scale_Members (L.Next, Factor);
      end if;
   end Scale_Members;

   procedure Scale (V : in out Json; Factor : Integer) is
   begin
      if V = null then
         return;
      end if;
      case V.K is
         when J_Num  => V.N := V.N * Factor;
         when J_Arr  => Scale_Elems (V.Elems, Factor);
         when J_Obj  => Scale_Members (V.Members, Factor);
         when others => null;
      end case;
   end Scale;

   function Less (A, B : Json) return Boolean is
     (A /= null and then B /= null and then A.K = J_Num and then B.K = J_Num
      and then A.N > B.N);

   procedure Bubble_Pass (L : in out Elem_List; Swapped : in out Boolean) is
      Tmp : Json;
   begin
      if L /= null and then L.Next /= null then
         if Less (L.Item, L.Next.Item) then
            Tmp := L.Item;
            L.Item := L.Next.Item;
            L.Next.Item := Tmp;
            Swapped := True;
         end if;
         Bubble_Pass (L.Next, Swapped);
      end if;
   end Bubble_Pass;

   procedure Sort_Array (V : in out Json) is
      Swapped : Boolean := True;
   begin
      if V = null or else V.K /= J_Arr then
         raise Path_Error with "sort: not an array";
      end if;
      while Swapped loop
         Swapped := False;
         Bubble_Pass (V.Elems, Swapped);
      end loop;
   end Sort_Array;

   procedure Rename_Keys (V : in out Json; From, To : String) is
      procedure Walk (L : in out Member_List) is
      begin
         if L /= null then
            if To_Str (L.Key) = From then
               L.Key := To_Buf (To);
            end if;
            Rename_Keys (L.Item, From, To);
            Walk (L.Next);
         end if;
      end Walk;

      procedure Walk_E (L : in out Elem_List) is
      begin
         if L /= null then
            Rename_Keys (L.Item, From, To);
            Walk_E (L.Next);
         end if;
      end Walk_E;
   begin
      if V /= null then
         if V.K = J_Obj then
            Walk (V.Members);
         elsif V.K = J_Arr then
            Walk_E (V.Elems);
         end if;
      end if;
   end Rename_Keys;

   ----------------------------
   -- Equivalence and stats --
   ----------------------------

   function Equivalent (A, B : Json) return Boolean;

   function Length (L : Member_List) return Natural is
     (if L = null then 0 else 1 + Length (L.Next));

   function Find_Member (L : Member_List; Key : Str_Buf) return Json is
      M : Member_List := L;
   begin
      while M /= null loop
         if M.Key = Key then
            return M.Item;
         end if;
         M := M.Next;
      end loop;
      raise Path_Error;
   end Find_Member;

   function Has_Member (L : Member_List; Key : Str_Buf) return Boolean is
     (L /= null and then (L.Key = Key or else Has_Member (L.Next, Key)));

   function Equivalent (A, B : Json) return Boolean is
   begin
      if A = null or else B = null then
         return A = null and then B = null;
      elsif A.K /= B.K then
         return False;
      end if;
      case A.K is
         when J_Bool | J_Num | J_Str =>
            return A = B;
         when J_Arr =>
            declare
               X : Elem_List := A.Elems;
               Y : Elem_List := B.Elems;
            begin
               while X /= null and then Y /= null loop
                  if not Equivalent (X.Item, Y.Item) then
                     return False;
                  end if;
                  X := X.Next;
                  Y := Y.Next;
               end loop;
               return X = null and then Y = null;
            end;
         when J_Obj =>
            if Length (A.Members) /= Length (B.Members) then
               return False;
            end if;
            declare
               M : Member_List := A.Members;
            begin
               while M /= null loop
                  if not Has_Member (B.Members, M.Key)
                    or else not Equivalent
                                  (M.Item, Find_Member (B.Members, M.Key))
                  then
                     return False;
                  end if;
                  M := M.Next;
               end loop;
               return True;
            end;
      end case;
   end Equivalent;

   type Stats is record
      Nulls, Bools, Nums, Strs, Arrs, Objs : Natural := 0;
      Depth : Natural := 0;
      Sum   : Integer := 0;
   end record;

   procedure Collect (V : Json; S : in out Stats; Level : Positive := 1) is
   begin
      S.Depth := Natural'Max (S.Depth, Level);
      if V = null then
         S.Nulls := S.Nulls + 1;
         return;
      end if;
      case V.K is
         when J_Bool => S.Bools := S.Bools + 1;
         when J_Num  =>
            S.Nums := S.Nums + 1;
            S.Sum := S.Sum + V.N;
         when J_Str  => S.Strs := S.Strs + 1;
         when J_Arr  =>
            S.Arrs := S.Arrs + 1;
            declare
               E : Elem_List := V.Elems;
            begin
               while E /= null loop
                  Collect (E.Item, S, Level + 1);
                  E := E.Next;
               end loop;
            end;
         when J_Obj  =>
            S.Objs := S.Objs + 1;
            declare
               M : Member_List := V.Members;
            begin
               while M /= null loop
                  Collect (M.Item, S, Level + 1);
                  M := M.Next;
               end loop;
            end;
      end case;
   end Collect;

   procedure Report (Title : String; V : Json) is
      S : Stats;
   begin
      Collect (V, S);
      Put_Line (Title & ": " & Image (V));
      Put_Line ("  nulls" & S.Nulls'Image & " bools" & S.Bools'Image
                & " nums" & S.Nums'Image & " strs" & S.Strs'Image
                & " arrs" & S.Arrs'Image & " objs" & S.Objs'Image
                & " depth" & S.Depth'Image & " sum" & S.Sum'Image);
   end Report;

   --------------------
   -- Undo history --
   --------------------

   Max_Hist : constant := 8;
   type History is array (1 .. Max_Hist) of Json;

   Doc   : Json;
   Hist  : History;
   N_Hist : Natural := 0;

   procedure Checkpoint is
   begin
      if N_Hist = Max_Hist then
         Hist (1 .. Max_Hist - 1) := Hist (2 .. Max_Hist);
         N_Hist := N_Hist - 1;
      end if;
      N_Hist := N_Hist + 1;
      Hist (N_Hist) := Doc;
   end Checkpoint;

   procedure Undo is
   begin
      if N_Hist > 0 then
         Doc := Hist (N_Hist);
         Hist (N_Hist) := null;
         N_Hist := N_Hist - 1;
      end if;
   end Undo;

   Doc_Text : constant String :=
     "{""store"": {""name"": ""corner"", ""open"": true," & ASCII.LF
     & " ""books"": [{""title"": ""ada"", ""price"": 30, ""tags"": [""lang""]},"
     & " {""title"": ""sql"", ""price"": 25, ""tags"": []},"
     & " {""title"": ""lisp"", ""price"": 40, ""tags"": [""lang"", ""old""]}],"
     & " ""ratings"": [5, 3, 9, 1, 7, 2]},"
     & " ""owner"": null, ""ids"": [3, -1, 4]}";

   Patch_Text : constant String :=
     "{""store"": {""open"": false, ""name"": null,"
     & " ""address"": {""city"": ""ghent"", ""zip"": 9000}},"
     & " ""owner"": ""ann"", ""ids"": [0]}";

   Copy, Patched : Json;

begin
   Doc := Parse (Doc_Text);
   Report ("parsed", Doc);
   Put_Line ("pretty:");
   Pretty (Doc);
   New_Line;

   Put_Line ("books[1].title = " & Image (Get (Doc, "store.books[1].title")));
   Put_Line ("books[2].tags = " & Image (Get (Doc, "store.books[2].tags")));
   Put_Line ("ratings = " & Image (Get (Doc, ".store.ratings")));

   Copy := Doc;
   Checkpoint;
   Set (Doc, "store.books[1].price", Num (27));
   Set (Doc, "store.books[3]", Parse ("{""title"": ""ml"", ""price"": 35}"));
   Set (Doc, "store.manager.name", Str ("bob"));
   Set (Doc, "store.manager.phones[2]", Num (555));
   Set (Doc, "stats", Empty_Arr);
   Report ("after set", Doc);
   Put_Line ("copy unchanged: " & Boolean'Image (Copy = Hist (1)));

   Checkpoint;
   Delete (Doc, "store.books[0]");
   Delete (Doc, "store.manager.phones");
   Delete (Doc, "ids[1]");
   Report ("after delete", Doc);

   Checkpoint;
   Patched := Doc;
   Merge (Patched, Parse (Patch_Text));
   Report ("patched", Patched);
   Doc := Patched;

   Checkpoint;
   Scale (Doc, 2);
   Sort_Array (Doc.Members.Item.Members.Next.Next.Item);
   Report ("scaled", Doc);
   declare
      R : Json := Get (Doc, "store.ratings");
   begin
      Sort_Array (R);
      Set (Doc, "store.ratings", R);
      Put_Line ("sorted ratings = " & Image (Get (Doc, "store.ratings")));
   end;
   Rename_Keys (Doc, "title", "name");
   Report ("renamed", Doc);

   begin
      Delete (Doc, "store.nothing");
   exception
      when X : Path_Error =>
         Put_Line ("delete failed: " & Ada.Exceptions.Exception_Message (X));
   end;
   begin
      Put_Line ("unexpected: " & Image (Get (Doc, "store.books[7].title")));
   exception
      when X : Path_Error =>
         Put_Line ("get failed: " & Ada.Exceptions.Exception_Message (X));
   end;
   declare
      V : Json;
   begin
      V := Parse ("{""a"": [1, 2,, 3]}");
      Put_Line ("unexpected: " & Image (V));
   exception
      when X : Parse_Error =>
         Put_Line ("parse failed: " & Ada.Exceptions.Exception_Message (X));
   end;

   Put_Line ("equivalence:");
   declare
      A : constant Json := Parse ("{""x"": 1, ""y"": [true, null], ""z"": {}}");
      B : constant Json := Parse ("{""z"": {}, ""y"": [true, null], ""x"": 1}");
      C : constant Json := Parse ("{""z"": {}, ""y"": [null, true], ""x"": 1}");
   begin
      Put_Line ("  A = B " & Boolean'Image (A = B)
                & ", A ~ B " & Boolean'Image (Equivalent (A, B))
                & ", A ~ C " & Boolean'Image (Equivalent (A, C)));
   end;

   Put_Line ("undo:");
   while N_Hist > 0 loop
      Undo;
      Put_Line ("  " & Image (Doc));
   end loop;
   Put_Line ("back to original: " & Boolean'Image (Doc = Copy));
   Doc := null;
   Copy := null;
   Patched := null;
   Report ("final", Doc);
end Opt_Corpus3_E02_Jsondoc;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: parsed: {"store":{"name":"corner","open":true,"books":[{"title":"ada","price":30,"tags":["lang"]},{"title":"sql","price":25,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]}],"ratings":[5,3,9,1,7,2]},"owner":null,"ids":[3,-1,4]}
--  OUTPUT:   nulls 1 bools 1 nums 12 strs 7 arrs 6 objs 5 depth 6 sum 128
--  OUTPUT: pretty:
--  OUTPUT: {
--  OUTPUT:   "store": {
--  OUTPUT:     "name": "corner",
--  OUTPUT:     "open": true,
--  OUTPUT:     "books": [
--  OUTPUT:       {
--  OUTPUT:         "title": "ada",
--  OUTPUT:         "price": 30,
--  OUTPUT:         "tags": [
--  OUTPUT:           "lang"
--  OUTPUT:         ]
--  OUTPUT:       },
--  OUTPUT:       {
--  OUTPUT:         "title": "sql",
--  OUTPUT:         "price": 25,
--  OUTPUT:         "tags": []
--  OUTPUT:       },
--  OUTPUT:       {
--  OUTPUT:         "title": "lisp",
--  OUTPUT:         "price": 40,
--  OUTPUT:         "tags": [
--  OUTPUT:           "lang",
--  OUTPUT:           "old"
--  OUTPUT:         ]
--  OUTPUT:       }
--  OUTPUT:     ],
--  OUTPUT:     "ratings": [
--  OUTPUT:       5,
--  OUTPUT:       3,
--  OUTPUT:       9,
--  OUTPUT:       1,
--  OUTPUT:       7,
--  OUTPUT:       2
--  OUTPUT:     ]
--  OUTPUT:   },
--  OUTPUT:   "owner": null,
--  OUTPUT:   "ids": [
--  OUTPUT:     3,
--  OUTPUT:     -1,
--  OUTPUT:     4
--  OUTPUT:   ]
--  OUTPUT: }
--  OUTPUT: books[1].title = "sql"
--  OUTPUT: books[2].tags = ["lang","old"]
--  OUTPUT: ratings = [5,3,9,1,7,2]
--  OUTPUT: after set: {"store":{"name":"corner","open":true,"books":[{"title":"ada","price":30,"tags":["lang"]},{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob","phones":[null,null,555]}},"owner":null,"ids":[3,-1,4],"stats":[]}
--  OUTPUT:   nulls 3 bools 1 nums 14 strs 9 arrs 8 objs 7 depth 6 sum 720
--  OUTPUT: copy unchanged: TRUE
--  OUTPUT: after delete: {"store":{"name":"corner","open":true,"books":[{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob"}},"owner":null,"ids":[3,4],"stats":[]}
--  OUTPUT:   nulls 1 bools 1 nums 11 strs 7 arrs 6 objs 6 depth 6 sum 136
--  OUTPUT: patched: {"store":{"open":false,"books":[{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob"},"address":{"city":"ghent","zip":9000}},"owner":"ann","ids":[0],"stats":[]}
--  OUTPUT:   nulls 0 bools 1 nums 11 strs 8 arrs 6 objs 7 depth 6 sum 9129
--  OUTPUT: scaled: {"store":{"open":false,"books":[{"title":"sql","price":54,"tags":[]},{"title":"lisp","price":80,"tags":["lang","old"]},{"title":"ml","price":70}],"ratings":[2,4,6,10,14,18],"manager":{"name":"bob"},"address":{"city":"ghent","zip":18000}},"owner":"ann","ids":[0],"stats":[]}
--  OUTPUT:   nulls 0 bools 1 nums 11 strs 8 arrs 6 objs 7 depth 6 sum 18258
--  OUTPUT: sorted ratings = [2,4,6,10,14,18]
--  OUTPUT: renamed: {"store":{"open":false,"books":[{"name":"sql","price":54,"tags":[]},{"name":"lisp","price":80,"tags":["lang","old"]},{"name":"ml","price":70}],"ratings":[2,4,6,10,14,18],"manager":{"name":"bob"},"address":{"city":"ghent","zip":18000}},"owner":"ann","ids":[0],"stats":[]}
--  OUTPUT:   nulls 0 bools 1 nums 11 strs 8 arrs 6 objs 7 depth 6 sum 18258
--  OUTPUT: delete failed: no member nothing
--  OUTPUT: get failed: index out of range at [7].title
--  OUTPUT: parse failed: unexpected ',' at 13
--  OUTPUT: equivalence:
--  OUTPUT:   A = B FALSE, A ~ B TRUE, A ~ C FALSE
--  OUTPUT: undo:
--  OUTPUT:   {"store":{"open":false,"books":[{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob"},"address":{"city":"ghent","zip":9000}},"owner":"ann","ids":[0],"stats":[]}
--  OUTPUT:   {"store":{"name":"corner","open":true,"books":[{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob"}},"owner":null,"ids":[3,4],"stats":[]}
--  OUTPUT:   {"store":{"name":"corner","open":true,"books":[{"title":"ada","price":30,"tags":["lang"]},{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob","phones":[null,null,555]}},"owner":null,"ids":[3,-1,4],"stats":[]}
--  OUTPUT:   {"store":{"name":"corner","open":true,"books":[{"title":"ada","price":30,"tags":["lang"]},{"title":"sql","price":25,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]}],"ratings":[5,3,9,1,7,2]},"owner":null,"ids":[3,-1,4]}
--  OUTPUT: back to original: TRUE
--  OUTPUT: final: null
--  OUTPUT:   nulls 1 bools 0 nums 0 strs 0 arrs 0 objs 0 depth 1 sum 0

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: parsed: {"store":{"name":"corner","open":true,"books":[{"title":"ada","price":30,"tags":["lang"]},{"title":"sql","price":25,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]}],"ratings":[5,3,9,1,7,2]},"owner":null,"ids":[3,-1,4]}
--  OUTPUT:   nulls 1 bools 1 nums 12 strs 7 arrs 6 objs 5 depth 6 sum 128
--  OUTPUT: pretty:
--  OUTPUT: {
--  OUTPUT:   "store": {
--  OUTPUT:     "name": "corner",
--  OUTPUT:     "open": true,
--  OUTPUT:     "books": [
--  OUTPUT:       {
--  OUTPUT:         "title": "ada",
--  OUTPUT:         "price": 30,
--  OUTPUT:         "tags": [
--  OUTPUT:           "lang"
--  OUTPUT:         ]
--  OUTPUT:       },
--  OUTPUT:       {
--  OUTPUT:         "title": "sql",
--  OUTPUT:         "price": 25,
--  OUTPUT:         "tags": []
--  OUTPUT:       },
--  OUTPUT:       {
--  OUTPUT:         "title": "lisp",
--  OUTPUT:         "price": 40,
--  OUTPUT:         "tags": [
--  OUTPUT:           "lang",
--  OUTPUT:           "old"
--  OUTPUT:         ]
--  OUTPUT:       }
--  OUTPUT:     ],
--  OUTPUT:     "ratings": [
--  OUTPUT:       5,
--  OUTPUT:       3,
--  OUTPUT:       9,
--  OUTPUT:       1,
--  OUTPUT:       7,
--  OUTPUT:       2
--  OUTPUT:     ]
--  OUTPUT:   },
--  OUTPUT:   "owner": null,
--  OUTPUT:   "ids": [
--  OUTPUT:     3,
--  OUTPUT:     -1,
--  OUTPUT:     4
--  OUTPUT:   ]
--  OUTPUT: }
--  OUTPUT: books[1].title = "sql"
--  OUTPUT: books[2].tags = ["lang","old"]
--  OUTPUT: ratings = [5,3,9,1,7,2]
--  OUTPUT: after set: {"store":{"name":"corner","open":true,"books":[{"title":"ada","price":30,"tags":["lang"]},{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob","phones":[null,null,555]}},"owner":null,"ids":[3,-1,4],"stats":[]}
--  OUTPUT:   nulls 3 bools 1 nums 14 strs 9 arrs 8 objs 7 depth 6 sum 720
--  OUTPUT: copy unchanged: TRUE
--  OUTPUT: after delete: {"store":{"name":"corner","open":true,"books":[{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob"}},"owner":null,"ids":[3,4],"stats":[]}
--  OUTPUT:   nulls 1 bools 1 nums 11 strs 7 arrs 6 objs 6 depth 6 sum 136
--  OUTPUT: patched: {"store":{"open":false,"books":[{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob"},"address":{"city":"ghent","zip":9000}},"owner":"ann","ids":[0],"stats":[]}
--  OUTPUT:   nulls 0 bools 1 nums 11 strs 8 arrs 6 objs 7 depth 6 sum 9129
--  OUTPUT: scaled: {"store":{"open":false,"books":[{"title":"sql","price":54,"tags":[]},{"title":"lisp","price":80,"tags":["lang","old"]},{"title":"ml","price":70}],"ratings":[2,4,6,10,14,18],"manager":{"name":"bob"},"address":{"city":"ghent","zip":18000}},"owner":"ann","ids":[0],"stats":[]}
--  OUTPUT:   nulls 0 bools 1 nums 11 strs 8 arrs 6 objs 7 depth 6 sum 18258
--  OUTPUT: sorted ratings = [2,4,6,10,14,18]
--  OUTPUT: renamed: {"store":{"open":false,"books":[{"name":"sql","price":54,"tags":[]},{"name":"lisp","price":80,"tags":["lang","old"]},{"name":"ml","price":70}],"ratings":[2,4,6,10,14,18],"manager":{"name":"bob"},"address":{"city":"ghent","zip":18000}},"owner":"ann","ids":[0],"stats":[]}
--  OUTPUT:   nulls 0 bools 1 nums 11 strs 8 arrs 6 objs 7 depth 6 sum 18258
--  OUTPUT: delete failed: no member nothing
--  OUTPUT: get failed: index out of range at [7].title
--  OUTPUT: parse failed: unexpected ',' at 13
--  OUTPUT: equivalence:
--  OUTPUT:   A = B FALSE, A ~ B TRUE, A ~ C FALSE
--  OUTPUT: undo:
--  OUTPUT:   {"store":{"open":false,"books":[{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob"},"address":{"city":"ghent","zip":9000}},"owner":"ann","ids":[0],"stats":[]}
--  OUTPUT:   {"store":{"name":"corner","open":true,"books":[{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob"}},"owner":null,"ids":[3,4],"stats":[]}
--  OUTPUT:   {"store":{"name":"corner","open":true,"books":[{"title":"ada","price":30,"tags":["lang"]},{"title":"sql","price":27,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]},{"title":"ml","price":35}],"ratings":[5,3,9,1,7,2],"manager":{"name":"bob","phones":[null,null,555]}},"owner":null,"ids":[3,-1,4],"stats":[]}
--  OUTPUT:   {"store":{"name":"corner","open":true,"books":[{"title":"ada","price":30,"tags":["lang"]},{"title":"sql","price":25,"tags":[]},{"title":"lisp","price":40,"tags":["lang","old"]}],"ratings":[5,3,9,1,7,2]},"owner":null,"ids":[3,-1,4]}
--  OUTPUT: back to original: TRUE
--  OUTPUT: final: null
--  OUTPUT:   nulls 1 bools 0 nums 0 strs 0 arrs 0 objs 0 depth 1 sum 0
