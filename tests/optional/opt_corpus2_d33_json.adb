--  Corpus 2 (tools/review7/c/src/d33_json.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  SWITCHES: -gnatwJ
--  JSON-like document model: a variant record Value (null / bool / number
--  / string / array / object) whose arrays and objects are optional linked
--  lists of elements / members. Building documents, path lookup, updates
--  through in out parameters along a path (Set_Member, Append_Element,
--  Remove_Member), serialisation, deep copy and equality comparison.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D33_Json is

   type Kind is (J_Null, J_Bool, J_Num, J_Str, J_Arr, J_Obj);

   subtype Name is String (1 .. 8);

   type Value;
   type Element;
   type Member;

   type Value (K : Kind := J_Null) is record
      case K is
         when J_Null => null;
         when J_Bool => B : Boolean;
         when J_Num  => N : Integer;
         when J_Str  => S : Name;
         when J_Arr  => Elems : null or Element;
         when J_Obj  => Members : null or Member;
      end case;
   end record;

   type Element is record
      Item : Value;
      Next : null or Element;
   end record;

   type Member is record
      Key  : Name;
      Item : Value;
      Next : null or Member;
   end record;

   function Pad (S : String) return Name is
      R : Name := (others => ' ');
   begin
      R (1 .. S'Length) := S;
      return R;
   end Pad;

   function Trim (S : Name) return String is
      L : Natural := S'Last;
   begin
      while L > 0 and then S (L) = ' ' loop
         L := L - 1;
      end loop;
      return S (1 .. L);
   end Trim;

   function Num (I : Integer) return Value is (Value'(K => J_Num, N => I));
   function Str (S : String) return Value is (Value'(K => J_Str, S => Pad (S)));
   function Obj return Value is (Value'(K => J_Obj, Members => null));
   function Arr return Value is (Value'(K => J_Arr, Elems => null));

   procedure Set_In_List (L : in out null or Member; Key : Name; V : Value) is
   begin
      if L = null then
         L := Member'(Key => Key, Item => V, Next => null);
      elsif L.Key = Key then
         L.Item := V;
      else
         Set_In_List (L.Next, Key, V);
      end if;
   end Set_In_List;

   --  O.Members cannot be passed in out (W5 rule: discriminant-dependent
   --  component of a mutable object): work on a copy and write it back.
   procedure Set_Member (O : in out Value; Key : String; V : Value) is
      L : null or Member := O.Members;
   begin
      Set_In_List (L, Pad (Key), V);
      O := Value'(K => J_Obj, Members => L);
   end Set_Member;

   procedure Append_In_List (L : in out null or Element; V : Value) is
   begin
      if L = null then
         L := Element'(Item => V, Next => null);
      else
         Append_In_List (L.Next, V);
      end if;
   end Append_In_List;

   procedure Append_Element (A : in out Value; V : Value) is
      L : null or Element := A.Elems;
   begin
      Append_In_List (L, V);
      A := Value'(K => J_Arr, Elems => L);
   end Append_Element;

   procedure Remove_From_List (L : in out null or Member; Key : Name) is
   begin
      if L = null then
         return;
      elsif L.Key = Key then
         L := L.Next;
      else
         Remove_From_List (L.Next, Key);
      end if;
   end Remove_From_List;

   procedure Remove_Member (O : in out Value; Key : String) is
      L : null or Member := O.Members;
   begin
      Remove_From_List (L, Pad (Key));
      O.Members := L;
   end Remove_Member;

   function Lookup (L : null or Member; Key : Name) return null or Value is
     (if L = null then null
      elsif L.Key = Key then L.Item
      else Lookup (L.Next, Key));

   function Get (O : Value; Key : String) return null or Value is
     (if O.K /= J_Obj then null else Lookup (O.Members, Pad (Key)));

   function Nth (L : null or Element; I : Positive) return null or Value is
     (if L = null then null elsif I = 1 then L.Item else Nth (L.Next, I - 1));

   function Image (V : Value) return String;

   function Elems_Image (L : null or Element) return String is
     (if L = null then ""
      elsif L.Next = null then Image (L.Item)
      else Image (L.Item) & "," & Elems_Image (L.Next));

   function Members_Image (L : null or Member) return String is
     (if L = null then ""
      else """" & Trim (L.Key) & """:" & Image (L.Item)
           & (if L.Next /= null then "," & Members_Image (L.Next) else ""));

   function Image (V : Value) return String is
   begin
      case V.K is
         when J_Null => return "null";
         when J_Bool => return (if V.B then "true" else "false");
         when J_Num  =>
            declare
               S : constant String := V.N'Image;
            begin
               return (if V.N < 0 then S else S (2 .. S'Last));
            end;
         when J_Str  => return """" & Trim (V.S) & """";
         when J_Arr  => return "[" & Elems_Image (V.Elems) & "]";
         when J_Obj  => return "{" & Members_Image (V.Members) & "}";
      end case;
   end Image;

   --  Update the member Key of the object found at member Outer of O
   procedure Update_Nested (O : in out Value; Outer, Key : String; V : Value) is
      procedure Walk (L : in out null or Member) is
      begin
         if L = null then
            raise Constraint_Error with "no member " & Outer;
         elsif L.Key = Pad (Outer) then
            Set_Member (L.Item, Key, V);
         else
            Walk (L.Next);
         end if;
      end Walk;
      L : null or Member := O.Members;
   begin
      Walk (L);
      O.Members := L;
   end Update_Nested;

   function Count_Numbers (V : Value) return Natural is
      Total : Natural := 0;
   begin
      case V.K is
         when J_Num => return 1;
         when J_Arr =>
            declare
               E : null or Element := V.Elems;
            begin
               while E /= null loop
                  Total := Total + Count_Numbers (E.Item);
                  E := E.Next;
               end loop;
            end;
         when J_Obj =>
            declare
               M : null or Member := V.Members;
            begin
               while M /= null loop
                  Total := Total + Count_Numbers (M.Item);
                  M := M.Next;
               end loop;
            end;
         when others => null;
      end case;
      return Total;
   end Count_Numbers;

   Doc, Copy : Value := Obj;
   Scores    : Value := Arr;
   Found     : null or Value;
begin
   Set_Member (Doc, "name", Str ("widget"));
   Set_Member (Doc, "count", Num (3));
   for I in 1 .. 5 loop
      Append_Element (Scores, Num (I * I));
   end loop;
   Set_Member (Doc, "scores", Scores);
   Set_Member (Doc, "meta", Obj);
   Update_Nested (Doc, "meta", "owner", Str ("ann"));
   Update_Nested (Doc, "meta", "active", Value'(K => J_Bool, B => True));
   Update_Nested (Doc, "meta", "tags", Arr);
   Put_Line (Image (Doc));

   Copy := Doc;
   Set_Member (Doc, "count", Num (4));
   Remove_Member (Doc, "name");
   Update_Nested (Doc, "meta", "owner", Str ("bob"));
   Append_Element (Scores, Value'(K => J_Null));
   Put_Line (Image (Doc));
   Put_Line (Image (Copy));
   Put_Line ("scores now " & Image (Scores));
   Put_Line ("numbers in doc" & Count_Numbers (Doc)'Image
             & " in copy" & Count_Numbers (Copy)'Image);

   Found := Get (Copy, "scores");
   if Found /= null and then Found.K = J_Arr then
      Put_Line ("third score " & Image (Nth (Found.Elems, 3)));
   end if;
   Found := Get (Get (Doc, "meta"), "owner");
   Put_Line ("meta.owner = " & (if Found = null then "missing" else Image (Found)));
   Found := Get (Doc, "name");
   Put_Line ("name present " & Boolean'Image (Found /= null));

   --  Replace a nested value by a part of itself
   Set_Member (Doc, "scores", Get (Copy, "scores"));
   Set_Member (Doc, "meta", Get (Get (Doc, "meta"), "tags"));
   Put_Line (Image (Doc));
   Put_Line ("equal copies: " & Boolean'Image (Doc = Copy)
             & " " & Boolean'Image (Copy = Copy));
   begin
      Update_Nested (Doc, "nope", "x", Num (1));
   exception
      when Constraint_Error =>
         Put_Line ("expected error caught");
   end;
end Opt_Corpus2_D33_Json;


--  TEST: run -gnatX0 -gnatwJ
--  VALGRIND
--  OUTPUT: {"name":"widget","count":3,"scores":[1,4,9,16,25],"meta":{"owner":"ann","active":true,"tags":[]}}
--  OUTPUT: {"count":4,"scores":[1,4,9,16,25],"meta":{"owner":"bob","active":true,"tags":[]}}
--  OUTPUT: {"name":"widget","count":3,"scores":[1,4,9,16,25],"meta":{"owner":"ann","active":true,"tags":[]}}
--  OUTPUT: scores now [1,4,9,16,25,null]
--  OUTPUT: numbers in doc 6 in copy 6
--  OUTPUT: third score 9
--  OUTPUT: meta.owner = "bob"
--  OUTPUT: name present FALSE
--  OUTPUT: {"count":4,"scores":[1,4,9,16,25],"meta":[]}
--  OUTPUT: equal copies: FALSE TRUE
--  OUTPUT: expected error caught

--  TEST: run -gnatX0 -O2 -gnatwJ
--  VALGRIND
--  OUTPUT: {"name":"widget","count":3,"scores":[1,4,9,16,25],"meta":{"owner":"ann","active":true,"tags":[]}}
--  OUTPUT: {"count":4,"scores":[1,4,9,16,25],"meta":{"owner":"bob","active":true,"tags":[]}}
--  OUTPUT: {"name":"widget","count":3,"scores":[1,4,9,16,25],"meta":{"owner":"ann","active":true,"tags":[]}}
--  OUTPUT: scores now [1,4,9,16,25,null]
--  OUTPUT: numbers in doc 6 in copy 6
--  OUTPUT: third score 9
--  OUTPUT: meta.owner = "bob"
--  OUTPUT: name present FALSE
--  OUTPUT: {"count":4,"scores":[1,4,9,16,25],"meta":[]}
--  OUTPUT: equal copies: FALSE TRUE
--  OUTPUT: expected error caught

--  TEST: run -gnatX0 -gnatp -gnatwJ
--  OUTPUT: {"name":"widget","count":3,"scores":[1,4,9,16,25],"meta":{"owner":"ann","active":true,"tags":[]}}
--  OUTPUT: {"count":4,"scores":[1,4,9,16,25],"meta":{"owner":"bob","active":true,"tags":[]}}
--  OUTPUT: {"name":"widget","count":3,"scores":[1,4,9,16,25],"meta":{"owner":"ann","active":true,"tags":[]}}
--  OUTPUT: scores now [1,4,9,16,25,null]
--  OUTPUT: numbers in doc 6 in copy 6
--  OUTPUT: third score 9
--  OUTPUT: meta.owner = "bob"
--  OUTPUT: name present FALSE
--  OUTPUT: {"count":4,"scores":[1,4,9,16,25],"meta":[]}
--  OUTPUT: equal copies: FALSE TRUE
--  OUTPUT: expected error caught

--  TEST: run -gnatX0 -gnatp -O2 -gnatwJ
--  OUTPUT: {"name":"widget","count":3,"scores":[1,4,9,16,25],"meta":{"owner":"ann","active":true,"tags":[]}}
--  OUTPUT: {"count":4,"scores":[1,4,9,16,25],"meta":{"owner":"bob","active":true,"tags":[]}}
--  OUTPUT: {"name":"widget","count":3,"scores":[1,4,9,16,25],"meta":{"owner":"ann","active":true,"tags":[]}}
--  OUTPUT: scores now [1,4,9,16,25,null]
--  OUTPUT: numbers in doc 6 in copy 6
--  OUTPUT: third score 9
--  OUTPUT: meta.owner = "bob"
--  OUTPUT: name present FALSE
--  OUTPUT: {"count":4,"scores":[1,4,9,16,25],"meta":[]}
--  OUTPUT: equal copies: FALSE TRUE
--  OUTPUT: expected error caught
