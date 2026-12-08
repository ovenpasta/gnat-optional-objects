--  Corpus 2 (tools/review7/c/src/d20_except.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Exceptions with live optionals: a parser for a tiny list language
--  ("(1 2 (3 4) 5)") building a tree of optional nodes; syntax errors
--  raise exceptions from deep recursion while partially built trees are
--  live in locals and in out parameters; handlers reset or keep partial
--  results; Constraint_Error from dereferencing null is caught; a
--  transaction-like update restores a saved copy on failure.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;

procedure Opt_Corpus2_D20_Except is

   type Node is record
      Is_List : Boolean := False;
      Value   : Integer := 0;
      Child   : null or Node;     --  first element when Is_List
      Next    : null or Node;     --  next sibling
   end record;
   subtype Tree is null or Node;

   Syntax_Error : exception;

   Src : String (1 .. 80);
   Len : Natural;
   Pos : Positive;

   procedure Skip is
   begin
      while Pos <= Len and then Src (Pos) = ' ' loop
         Pos := Pos + 1;
      end loop;
   end Skip;

   procedure Parse_Item (T : out Tree);

   procedure Parse_Seq (First : in out Tree) is
      Item : Tree;
   begin
      Skip;
      if Pos > Len then
         raise Syntax_Error with "missing ) at end";
      elsif Src (Pos) = ')' then
         Pos := Pos + 1;
         return;
      end if;
      Parse_Item (Item);
      Parse_Seq (Item.Next);
      First := Item;
   end Parse_Seq;

   procedure Parse_Item (T : out Tree) is
   begin
      Skip;
      if Pos > Len then
         raise Syntax_Error with "unexpected end at" & Pos'Image;
      end if;
      case Src (Pos) is
         when '(' =>
            Pos := Pos + 1;
            T := Node'(Is_List => True, others => <>);
            Parse_Seq (T.Child);
         when '0' .. '9' | '-' =>
            declare
               Start : constant Positive := Pos;
            begin
               Pos := Pos + 1;
               while Pos <= Len and then Src (Pos) in '0' .. '9' loop
                  Pos := Pos + 1;
               end loop;
               T := Node'(Value => Integer'Value (Src (Start .. Pos - 1)),
                          others => <>);
            end;
         when others =>
            raise Syntax_Error with "bad char '" & Src (Pos) & "' at" & Pos'Image;
      end case;
   end Parse_Item;

   function Parse (S : String) return Tree is
      T : Tree;
   begin
      Len := S'Length;
      Src (1 .. Len) := S;
      Pos := 1;
      Parse_Item (T);
      Skip;
      if Pos <= Len then
         raise Syntax_Error with "trailing text at" & Pos'Image;
      end if;
      return T;
   end Parse;

   function Image (T : Tree) return String is
     (if T = null then ""
      elsif T.Is_List then
         "(" & Image (T.Child) & ")" & (if T.Next /= null then " " else "")
         & Image (T.Next)
      else
         T.Value'Image & (if T.Next /= null then "" else "") & Image (T.Next));

   function Sum (T : Tree) return Integer is
     (if T = null then 0
      else (if T.Is_List then Sum (T.Child) else T.Value) + Sum (T.Next));

   function Depth (T : Tree) return Natural is
     (if T = null then 0
      else Natural'Max ((if T.Is_List then 1 + Depth (T.Child) else 0),
                        Depth (T.Next)));

   --  strict product: raises Constraint_Error on overflow, leaving Acc as is
   procedure Multiply_Into (Acc : in out Tree; T : Tree) is
      pragma Unsuppress (Overflow_Check);         --  also under -gnatp
   begin
      if T = null then
         return;
      elsif T.Is_List then
         Multiply_Into (Acc, T.Child);
      else
         Acc.Value := Acc.Value * T.Value;
      end if;
      Multiply_Into (Acc, T.Next);
   end Multiply_Into;

   Inputs : constant array (1 .. 8) of String (1 .. 24) :=
     ["(1 2 (3 4) 5)           ",
      "(1 (2 (3 (4 (5)))))     ",
      "(1 2 x)                 ",
      "((1 2) (3 4)            ",
      "42                      ",
      "(1 2) 3                 ",
      "(100000 100000 100000)  ",
      "(-5 (6 -7) ())          "];

   Last_Good : Tree;
   Errors    : Natural := 0;
begin
   for S of Inputs loop
      declare
         T : Tree;
      begin
         T := Parse (S);
         Put_Line ("ok  " & Image (T) & "  sum" & Sum (T)'Image
                   & " depth" & Depth (T)'Image);
         declare
            Acc   : Tree := Node'(Value => 1, others => <>);
            Saved : constant Tree := Acc;
         begin
            Multiply_Into (Acc, T);
            Put_Line ("    product" & Acc.Value'Image);
         exception
            when Constraint_Error =>
               Acc := Saved;
               Put_Line ("    product overflow, restored" & Acc.Value'Image);
         end;
         Last_Good := T;
      exception
         when E : Syntax_Error =>
            Errors := Errors + 1;
            Put_Line ("err " & Exception_Message (E));
            T := null;
      end;
   end loop;
   Put_Line ("errors" & Errors'Image & " last good " & Image (Last_Good));

   --  dereferencing a null part raises Constraint_Error
   declare
      pragma Unsuppress (Access_Check);           --  also under -gnatp
   begin
      Put_Line ("child of leaf:" & Last_Good.Child.Child.Value'Image);
   exception
      when Constraint_Error =>
         Put_Line ("null dereference caught");
   end;

   --  exception raised in the middle of an update of a global tree
   declare
      Backup : constant Tree := Last_Good;
      procedure Risky (T : in out Tree; N : Natural) is
      begin
         if T = null then
            raise Program_Error with "ran off the end";
         end if;
         T.Value := T.Value + 1000;
         if N > 0 then
            Risky (T.Next, N - 1);
         end if;
      end Risky;
   begin
      Risky (Last_Good.Child, 10);
   exception
      when E : Program_Error =>
         Put_Line ("risky: " & Exception_Message (E) & " now "
                   & Image (Last_Good));
         Last_Good := Backup;
   end;
   Put_Line ("restored " & Image (Last_Good));
end Opt_Corpus2_D20_Except;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: ok  ( 1 2( 3 4)  5)  sum 15 depth 2
--  OUTPUT:     product 120
--  OUTPUT: ok  ( 1( 2( 3( 4( 5)))))  sum 15 depth 5
--  OUTPUT:     product 120
--  OUTPUT: err bad char 'x' at 6
--  OUTPUT: err missing ) at end
--  OUTPUT: ok   42  sum 42 depth 0
--  OUTPUT:     product 42
--  OUTPUT: err trailing text at 7
--  OUTPUT: ok  ( 100000 100000 100000)  sum 300000 depth 1
--  OUTPUT:     product overflow, restored 1
--  OUTPUT: ok  (-5( 6-7) ())  sum-6 depth 2
--  OUTPUT:     product 210
--  OUTPUT: errors 3 last good (-5( 6-7) ())
--  OUTPUT: null dereference caught
--  OUTPUT: risky: ran off the end now ( 995( 6-7) ())
--  OUTPUT: restored (-5( 6-7) ())

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: ok  ( 1 2( 3 4)  5)  sum 15 depth 2
--  OUTPUT:     product 120
--  OUTPUT: ok  ( 1( 2( 3( 4( 5)))))  sum 15 depth 5
--  OUTPUT:     product 120
--  OUTPUT: err bad char 'x' at 6
--  OUTPUT: err missing ) at end
--  OUTPUT: ok   42  sum 42 depth 0
--  OUTPUT:     product 42
--  OUTPUT: err trailing text at 7
--  OUTPUT: ok  ( 100000 100000 100000)  sum 300000 depth 1
--  OUTPUT:     product overflow, restored 1
--  OUTPUT: ok  (-5( 6-7) ())  sum-6 depth 2
--  OUTPUT:     product 210
--  OUTPUT: errors 3 last good (-5( 6-7) ())
--  OUTPUT: null dereference caught
--  OUTPUT: risky: ran off the end now ( 995( 6-7) ())
--  OUTPUT: restored (-5( 6-7) ())

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: ok  ( 1 2( 3 4)  5)  sum 15 depth 2
--  OUTPUT:     product 120
--  OUTPUT: ok  ( 1( 2( 3( 4( 5)))))  sum 15 depth 5
--  OUTPUT:     product 120
--  OUTPUT: err bad char 'x' at 6
--  OUTPUT: err missing ) at end
--  OUTPUT: ok   42  sum 42 depth 0
--  OUTPUT:     product 42
--  OUTPUT: err trailing text at 7
--  OUTPUT: ok  ( 100000 100000 100000)  sum 300000 depth 1
--  OUTPUT:     product overflow, restored 1
--  OUTPUT: ok  (-5( 6-7) ())  sum-6 depth 2
--  OUTPUT:     product 210
--  OUTPUT: errors 3 last good (-5( 6-7) ())
--  OUTPUT: null dereference caught
--  OUTPUT: risky: ran off the end now ( 995( 6-7) ())
--  OUTPUT: restored (-5( 6-7) ())

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: ok  ( 1 2( 3 4)  5)  sum 15 depth 2
--  OUTPUT:     product 120
--  OUTPUT: ok  ( 1( 2( 3( 4( 5)))))  sum 15 depth 5
--  OUTPUT:     product 120
--  OUTPUT: err bad char 'x' at 6
--  OUTPUT: err missing ) at end
--  OUTPUT: ok   42  sum 42 depth 0
--  OUTPUT:     product 42
--  OUTPUT: err trailing text at 7
--  OUTPUT: ok  ( 100000 100000 100000)  sum 300000 depth 1
--  OUTPUT:     product overflow, restored 1
--  OUTPUT: ok  (-5( 6-7) ())  sum-6 depth 2
--  OUTPUT:     product 210
--  OUTPUT: errors 3 last good (-5( 6-7) ())
--  OUTPUT: null dereference caught
--  OUTPUT: risky: ran off the end now ( 995( 6-7) ())
--  OUTPUT: restored (-5( 6-7) ())
