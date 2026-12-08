--  Non-interference corpus (review6/corpus/src/c18_json.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  A JSON-like value tree: a variant record (case on Kind) with optional
--  sub-values: arrays as optional element lists, objects as optional
--  member lists with wrapped-string keys. Building, printing, lookup by
--  path, in-place updates through in out parameters on variant-dependent
--  optional components, loops over variant-dependent array components.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C18_Json is

   type Kind is (J_Null, J_Bool, J_Num, J_Str, J_Arr, J_Obj);

   type Key (L : Natural) is record
      S : String (1 .. L);
   end record;

   type Value;

   type Elem is record
      V    : null or Value;
      Next : null or Elem;
   end record;

   type Member is record
      K    : null or Key;
      V    : null or Value;
      Next : null or Member;
   end record;

   type Digits_Arr is array (1 .. 4) of Natural;

   type Value (K : Kind := J_Null) is record
      case K is
         when J_Null => null;
         when J_Bool => B : Boolean;
         when J_Num  => N : Integer; Hist : Digits_Arr := (others => 0);
         when J_Str  => S : null or Key;
         when J_Arr  => Items : null or Elem;
         when J_Obj  => Members : null or Member;
      end case;
   end record;

   subtype J is null or Value;

   function Num (I : Integer) return J is (Value'(J_Num, I, (others => 0)));
   function Str (S : String) return J is (Value'(J_Str, Key'(S'Length, S)));
   function Bool (B : Boolean) return J is (Value'(J_Bool, B));

   function Arr return J is (Value'(K => J_Arr, Items => null));
   function Obj return J is (Value'(K => J_Obj, Members => null));

   procedure Push (A : in out J; V : J) is
      procedure Add (E : in out null or Elem) is
      begin
         if E = null then
            E := Elem'(V => V, Next => null);
         else
            Add (E.Next);
         end if;
      end Add;
   begin
      Add (A.Items);
   end Push;

   procedure Set (O : in out J; K : String; V : J) is
      procedure Add (M : in out null or Member) is
      begin
         if M = null then
            M := Member'(K => Key'(K'Length, K), V => V, Next => null);
         elsif M.K.S = K then
            M.V := V;
         else
            Add (M.Next);
         end if;
      end Add;
   begin
      Add (O.Members);
   end Set;

   function Image (V : J) return String;

   function Items_Image (E : null or Elem) return String is
     (if E = null then ""
      else Image (E.V) & (if E.Next = null then "" else ",")
           & Items_Image (E.Next));

   function Members_Image (M : null or Member) return String is
     (if M = null then ""
      else """" & M.K.S & """:" & Image (M.V)
           & (if M.Next = null then "" else ",") & Members_Image (M.Next));

   function Image (V : J) return String is
   begin
      if V = null then
         return "undefined";
      end if;
      case V.K is
         when J_Null => return "null";
         when J_Bool => return (if V.B then "true" else "false");
         when J_Num  =>
            declare
               S : constant String := V.N'Image;
            begin
               return S (S'First + (if V.N < 0 then 0 else 1) .. S'Last);
            end;
         when J_Str  => return """" & V.S.S & """";
         when J_Arr  => return "[" & Items_Image (V.Items) & "]";
         when J_Obj  => return "{" & Members_Image (V.Members) & "}";
      end case;
   end Image;

   function Get (O : J; K : String) return J is
      M : null or Member := O.Members;
   begin
      while M /= null loop
         if M.K.S = K then
            return M.V;
         end if;
         M := M.Next;
      end loop;
      return null;
   end Get;

   procedure Increment_All (V : in out J) is
   begin
      if V = null then
         return;
      end if;
      case V.K is
         when J_Num =>
            V.N := V.N + 1;
            for D of V.Hist loop
               D := D + 1;
            end loop;
         when J_Arr =>
            declare
               procedure Walk (E : in out null or Elem) is
               begin
                  if E /= null then
                     Increment_All (E.V);
                     Walk (E.Next);
                  end if;
               end Walk;
            begin
               Walk (V.Items);
            end;
         when J_Obj =>
            declare
               procedure Walk (M : in out null or Member) is
               begin
                  if M /= null then
                     Increment_All (M.V);
                     Walk (M.Next);
                  end if;
               end Walk;
            begin
               Walk (V.Members);
            end;
         when others =>
            null;
      end case;
   end Increment_All;

   procedure Upper_Strings (V : in out J) is
   begin
      if V /= null and then V.K = J_Str then
         for C of V.S.S loop
            if C in 'a' .. 'z' then
               C := Character'Val (Character'Pos (C) - 32);
            end if;
         end loop;
      elsif V /= null and then V.K = J_Arr then
         Upper_Strings (V.Items.V);
      end if;
   end Upper_Strings;

   Doc, Tags : J;
begin
   Doc := Obj;
   Set (Doc, "name", Str ("widget"));
   Set (Doc, "count", Num (41));
   Tags := Arr;
   Push (Tags, Str ("red"));
   Push (Tags, Num (-2));
   Push (Tags, Bool (False));
   Push (Tags, Value'(K => J_Null));
   Set (Doc, "tags", Tags);
   Set (Doc, "nested", Obj);
   Put_Line (Image (Doc));

   Increment_All (Doc);
   Set (Doc, "name", Str ("gadget"));
   Put_Line (Image (Doc));
   Put_Line ("count = " & Image (Get (Doc, "count"))
             & ", tags = " & Image (Get (Doc, "tags"))
             & ", missing = " & Image (Get (Doc, "missing")));

   Tags := Get (Doc, "tags");
   Upper_Strings (Tags);
   Set (Doc, "tags", Tags);
   Set (Doc, "copy", Doc);
   Put_Line (Image (Doc));
   Put_Line ("hist:" & Natural'Image
     (Get (Doc, "count").Hist'Reduce ("+", 0)));
   Doc := null;
   Tags := null;
end Opt_Corpus_C18_Json;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: {"name":"widget","count":41,"tags":["red",-2,false,null],"nested":{}}
--  OUTPUT: {"name":"gadget","count":42,"tags":["red",-1,false,null],"nested":{}}
--  OUTPUT: count = 42, tags = ["red",-1,false,null], missing = undefined
--  OUTPUT: {"name":"gadget","count":42,"tags":["RED",-1,false,null],"nested":{},"copy":{"name":"gadget","count":42,"tags":["RED",-1,false,null],"nested":{}}}
--  OUTPUT: hist: 4

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: {"name":"widget","count":41,"tags":["red",-2,false,null],"nested":{}}
--  OUTPUT: {"name":"gadget","count":42,"tags":["red",-1,false,null],"nested":{}}
--  OUTPUT: count = 42, tags = ["red",-1,false,null], missing = undefined
--  OUTPUT: {"name":"gadget","count":42,"tags":["RED",-1,false,null],"nested":{},"copy":{"name":"gadget","count":42,"tags":["RED",-1,false,null],"nested":{}}}
--  OUTPUT: hist: 4

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: {"name":"widget","count":41,"tags":["red",-2,false,null],"nested":{}}
--  OUTPUT: {"name":"gadget","count":42,"tags":["red",-1,false,null],"nested":{}}
--  OUTPUT: count = 42, tags = ["red",-1,false,null], missing = undefined
--  OUTPUT: {"name":"gadget","count":42,"tags":["RED",-1,false,null],"nested":{},"copy":{"name":"gadget","count":42,"tags":["RED",-1,false,null],"nested":{}}}
--  OUTPUT: hist: 4

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: {"name":"widget","count":41,"tags":["red",-2,false,null],"nested":{}}
--  OUTPUT: {"name":"gadget","count":42,"tags":["red",-1,false,null],"nested":{}}
--  OUTPUT: count = 42, tags = ["red",-1,false,null], missing = undefined
--  OUTPUT: {"name":"gadget","count":42,"tags":["RED",-1,false,null],"nested":{},"copy":{"name":"gadget","count":42,"tags":["RED",-1,false,null],"nested":{}}}
--  OUTPUT: hist: 4
