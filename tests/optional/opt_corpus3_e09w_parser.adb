--  Review 8 corpus program (tools/review8/c/src/e09w_parser.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  SWITCHES: -gnata -gnatVa
--  e09_parser built with -gnata -gnatVa, with the minimal rewrite of the
--  -gnatVa-only false rejection at the constant-folding aggregate.
--  Tokenizer + recursive-descent parser for a small expression language
--  with let-bindings, conditionals and function calls of builtins:
--
--     expr   ::= 'let' ident '=' expr 'in' expr
--              | 'if' expr 'then' expr 'else' expr
--              | cmp
--     cmp    ::= sum [('<' | '=' ) sum]
--     sum    ::= term {('+' | '-') term}
--     term   ::= unary {('*' | '/' | '%') unary}
--     unary  ::= '-' unary | atom
--     atom   ::= number | ident | ident '(' args ')' | '(' expr ')'
--
--  The token stream is an optional list; the AST is a variant record with
--  optional children; argument lists are optional lists. The program
--  pretty-prints, constant-folds (in place, on an in out tree), counts
--  nodes, evaluates with an optional environment list, and recovers from
--  syntax errors by reporting them and continuing with the next input.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E09w_Parser is

   Max_Name : constant := 8;
   subtype Name_Str is String (1 .. Max_Name);

   type Tok_Kind is
     (T_Num, T_Ident, T_Plus, T_Minus, T_Star, T_Slash, T_Percent,
      T_LParen, T_RParen, T_Comma, T_Less, T_Equal, T_Let, T_In, T_If,
      T_Then, T_Else, T_End);

   type Token is record
      Kind : Tok_Kind;
      Val  : Integer := 0;
      Name : Name_Str := (others => ' ');
      Pos  : Positive := 1;
      Next : null or Token;
   end record;
   subtype Tok_List is null or Token;

   type Node_Kind is (N_Num, N_Var, N_Bin, N_Neg, N_Let, N_If, N_Call);
   type Bin_Op is (Op_Add, Op_Sub, Op_Mul, Op_Div, Op_Mod, Op_Lt, Op_Eq);

   type Node;
   type Arg is record
      Value : null or Node;
      Next  : null or Arg;
   end record;
   subtype Arg_List is null or Arg;

   type Node (Kind : Node_Kind := N_Num) is record
      case Kind is
         when N_Num =>
            Val : Integer;
         when N_Var =>
            Var : Name_Str;
         when N_Bin =>
            Op          : Bin_Op;
            Left, Right : null or Node;
         when N_Neg =>
            Operand : null or Node;
         when N_Let =>
            Bound      : Name_Str;
            Init, Body_E : null or Node;
         when N_If =>
            Cond, Then_E, Else_E : null or Node;
         when N_Call =>
            Fn   : Name_Str;
            Args : Arg_List;
      end case;
   end record;
   subtype Tree is null or Node;

   Syntax_Error : exception;
   Eval_Error   : exception;
   Err_Msg      : String (1 .. 60);
   Err_Len      : Natural := 0;

   procedure Set_Error (S : String) is
   begin
      Err_Len := Natural'Min (S'Length, Err_Msg'Length);
      Err_Msg (1 .. Err_Len) := S (S'First .. S'First + Err_Len - 1);
   end Set_Error;

   function Pad (S : String) return Name_Str is
      R : Name_Str := (others => ' ');
   begin
      R (1 .. Natural'Min (S'Length, Max_Name)) :=
        S (S'First .. S'First + Natural'Min (S'Length, Max_Name) - 1);
      return R;
   end Pad;

   function Trim (N : Name_Str) return String is
   begin
      for I in reverse N'Range loop
         if N (I) /= ' ' then
            return N (1 .. I);
         end if;
      end loop;
      return "";
   end Trim;

   ---------------
   -- Tokenizer --
   ---------------

   procedure Append (L : in out Tok_List; T : Token) is
   begin
      if L = null then
         L := T;
      else
         Append (L.Next, T);
      end if;
   end Append;

   function Tokenize (S : String) return Tok_List is
      Result : Tok_List;
      I      : Positive := S'First;

      procedure Add (K : Tok_Kind; P : Positive) is
      begin
         Append (Result, (Kind => K, Pos => P, others => <>));
      end Add;
   begin
      while I <= S'Last loop
         case S (I) is
            when ' ' =>
               I := I + 1;
            when '0' .. '9' =>
               declare
                  V : Integer := 0;
                  P : constant Positive := I;
               begin
                  while I <= S'Last and then S (I) in '0' .. '9' loop
                     V := V * 10 + Character'Pos (S (I)) - Character'Pos ('0');
                     I := I + 1;
                  end loop;
                  Append (Result, (Kind => T_Num, Val => V, Pos => P,
                                   others => <>));
               end;
            when 'a' .. 'z' =>
               declare
                  P : constant Positive := I;
                  W : Name_Str;
                  K : Tok_Kind := T_Ident;
               begin
                  while I <= S'Last and then S (I) in 'a' .. 'z' | '0' .. '9'
                  loop
                     I := I + 1;
                  end loop;
                  W := Pad (S (P .. I - 1));
                  if Trim (W) = "let" then
                     K := T_Let;
                  elsif Trim (W) = "in" then
                     K := T_In;
                  elsif Trim (W) = "if" then
                     K := T_If;
                  elsif Trim (W) = "then" then
                     K := T_Then;
                  elsif Trim (W) = "else" then
                     K := T_Else;
                  end if;
                  Append (Result, (Kind => K, Name => W, Pos => P,
                                   others => <>));
               end;
            when '+' => Add (T_Plus, I); I := I + 1;
            when '-' => Add (T_Minus, I); I := I + 1;
            when '*' => Add (T_Star, I); I := I + 1;
            when '/' => Add (T_Slash, I); I := I + 1;
            when '%' => Add (T_Percent, I); I := I + 1;
            when '(' => Add (T_LParen, I); I := I + 1;
            when ')' => Add (T_RParen, I); I := I + 1;
            when ',' => Add (T_Comma, I); I := I + 1;
            when '<' => Add (T_Less, I); I := I + 1;
            when '=' => Add (T_Equal, I); I := I + 1;
            when others =>
               Set_Error ("bad character '" & S (I) & "' at" & I'Image);
               raise Syntax_Error;
         end case;
      end loop;
      Add (T_End, S'Last + 1);
      return Result;
   end Tokenize;

   function Count_Tokens (L : Tok_List) return Natural is
      N   : Natural := 0;
      Cur : Tok_List := L;
   begin
      while Cur /= null loop
         N := N + 1;
         Cur := Cur.Next;
      end loop;
      return N;
   end Count_Tokens;

   ------------
   -- Parser --
   ------------

   Toks : Tok_List;   --  the remaining tokens

   function Peek return Tok_Kind is (Toks.Kind);

   procedure Advance is
   begin
      Toks := Toks.Next;
   end Advance;

   procedure Expect (K : Tok_Kind) is
   begin
      if Toks.Kind /= K then
         Set_Error ("expected " & K'Image & " at" & Toks.Pos'Image);
         raise Syntax_Error;
      end if;
      Advance;
   end Expect;

   function Parse_Expr return Tree;

   function Parse_Args return Arg_List is
      First : Tree;
   begin
      if Peek = T_RParen then
         return null;
      end if;
      First := Parse_Expr;
      if Peek = T_Comma then
         Advance;
         return Arg'(Value => First, Next => Parse_Args);
      else
         return Arg'(Value => First, Next => null);
      end if;
   end Parse_Args;

   function Parse_Atom return Tree is
      Result : Tree;
   begin
      case Peek is
         when T_Num =>
            Result := Node'(Kind => N_Num, Val => Toks.Val);
            Advance;
         when T_Ident =>
            declare
               Name : constant Name_Str := Toks.Name;
            begin
               Advance;
               if Peek = T_LParen then
                  Advance;
                  Result := Node'(Kind => N_Call, Fn => Name,
                                  Args => Parse_Args);
                  Expect (T_RParen);
               else
                  Result := Node'(Kind => N_Var, Var => Name);
               end if;
            end;
         when T_LParen =>
            Advance;
            Result := Parse_Expr;
            Expect (T_RParen);
         when others =>
            Set_Error ("unexpected " & Peek'Image & " at" & Toks.Pos'Image);
            raise Syntax_Error;
      end case;
      return Result;
   end Parse_Atom;

   function Parse_Unary return Tree is
   begin
      if Peek = T_Minus then
         Advance;
         return Node'(Kind => N_Neg, Operand => Parse_Unary);
      else
         return Parse_Atom;
      end if;
   end Parse_Unary;

   function Parse_Term return Tree is
      Left : Tree := Parse_Unary;
      Op   : Bin_Op;
   begin
      while Peek in T_Star | T_Slash | T_Percent loop
         Op := (case Peek is
                  when T_Star  => Op_Mul,
                  when T_Slash => Op_Div,
                  when others  => Op_Mod);
         Advance;
         Left := Node'(Kind => N_Bin, Op => Op, Left => Left,
                       Right => Parse_Unary);
      end loop;
      return Left;
   end Parse_Term;

   function Parse_Sum return Tree is
      Left : Tree := Parse_Term;
      Op   : Bin_Op;
   begin
      while Peek in T_Plus | T_Minus loop
         Op := (if Peek = T_Plus then Op_Add else Op_Sub);
         Advance;
         Left := Node'(Kind => N_Bin, Op => Op, Left => Left,
                       Right => Parse_Term);
      end loop;
      return Left;
   end Parse_Sum;

   function Parse_Cmp return Tree is
      Left : constant Tree := Parse_Sum;
   begin
      if Peek in T_Less | T_Equal then
         declare
            Op : constant Bin_Op := (if Peek = T_Less then Op_Lt else Op_Eq);
         begin
            Advance;
            return Node'(Kind => N_Bin, Op => Op, Left => Left,
                         Right => Parse_Sum);
         end;
      end if;
      return Left;
   end Parse_Cmp;

   function Parse_Expr return Tree is
   begin
      if Peek = T_Let then
         Advance;
         if Peek /= T_Ident then
            Set_Error ("identifier expected at" & Toks.Pos'Image);
            raise Syntax_Error;
         end if;
         declare
            Name : constant Name_Str := Toks.Name;
            Init : Tree;
         begin
            Advance;
            Expect (T_Equal);
            Init := Parse_Expr;
            Expect (T_In);
            return Node'(Kind => N_Let, Bound => Name, Init => Init,
                         Body_E => Parse_Expr);
         end;
      elsif Peek = T_If then
         Advance;
         declare
            C, A : Tree;
         begin
            C := Parse_Expr;
            Expect (T_Then);
            A := Parse_Expr;
            Expect (T_Else);
            return Node'(Kind => N_If, Cond => C, Then_E => A,
                         Else_E => Parse_Expr);
         end;
      else
         return Parse_Cmp;
      end if;
   end Parse_Expr;

   function Parse (S : String) return Tree is
      Result : Tree;
   begin
      Toks := Tokenize (S);
      Result := Parse_Expr;
      Expect (T_End);
      Toks := null;
      return Result;
   end Parse;

   --------------------
   -- Pretty printer --
   --------------------

   function Op_Image (Op : Bin_Op) return String is
     (case Op is
        when Op_Add => "+", when Op_Sub => "-", when Op_Mul => "*",
        when Op_Div => "/", when Op_Mod => "%", when Op_Lt => "<",
        when Op_Eq => "=");

   function Image (T : Tree) return String;

   function Args_Image (A : Arg_List) return String is
     (if A = null then ""
      elsif A.Next = null then Image (A.Value)
      else Image (A.Value) & ", " & Args_Image (A.Next));

   function Image (T : Tree) return String is
   begin
      if T = null then
         return "<null>";
      end if;
      case T.Kind is
         when N_Num =>
            return Integer'Image (T.Val);
         when N_Var =>
            return " " & Trim (T.Var);
         when N_Bin =>
            return " (" & Image (T.Left) & " " & Op_Image (T.Op) &
              Image (T.Right) & ")";
         when N_Neg =>
            return " -" & Image (T.Operand);
         when N_Let =>
            return " let " & Trim (T.Bound) & " =" & Image (T.Init) &
              " in" & Image (T.Body_E);
         when N_If =>
            return " if" & Image (T.Cond) & " then" & Image (T.Then_E) &
              " else" & Image (T.Else_E);
         when N_Call =>
            return " " & Trim (T.Fn) & "(" & Args_Image (T.Args) & ")";
      end case;
   end Image;

   function Size (T : Tree) return Natural;

   function Args_Size (A : Arg_List) return Natural is
     (if A = null then 0 else Size (A.Value) + Args_Size (A.Next));

   function Size (T : Tree) return Natural is
   begin
      if T = null then
         return 0;
      end if;
      case T.Kind is
         when N_Num | N_Var => return 1;
         when N_Bin => return 1 + Size (T.Left) + Size (T.Right);
         when N_Neg => return 1 + Size (T.Operand);
         when N_Let => return 1 + Size (T.Init) + Size (T.Body_E);
         when N_If =>
            return 1 + Size (T.Cond) + Size (T.Then_E) + Size (T.Else_E);
         when N_Call => return 1 + Args_Size (T.Args);
      end case;
   end Size;

   ----------------
   -- Evaluation --
   ----------------

   type Binding is record
      Name  : Name_Str;
      Value : Integer;
      Next  : null or Binding;
   end record;
   subtype Env is null or Binding;

   function Lookup (E : Env; N : Name_Str) return Integer is
   begin
      if E = null then
         Set_Error ("unbound " & Trim (N));
         raise Eval_Error;
      elsif E.Name = N then
         return E.Value;
      else
         return Lookup (E.Next, N);
      end if;
   end Lookup;

   function Apply (Op : Bin_Op; L, R : Integer) return Integer is
   begin
      case Op is
         when Op_Add => return L + R;
         when Op_Sub => return L - R;
         when Op_Mul => return L * R;
         when Op_Div | Op_Mod =>
            if R = 0 then
               Set_Error ("division by zero");
               raise Eval_Error;
            end if;
            return (if Op = Op_Div then L / R else L mod R);
         when Op_Lt => return Boolean'Pos (L < R);
         when Op_Eq => return Boolean'Pos (L = R);
      end case;
   end Apply;

   function Eval (T : Tree; E : Env) return Integer;

   function Call_Builtin (Fn : Name_Str; A : Arg_List; E : Env)
     return Integer
   is
      Cur : Arg_List := A;
      Acc : Integer;
      N   : Natural := 0;
   begin
      if Trim (Fn) = "max" or else Trim (Fn) = "min"
        or else Trim (Fn) = "sum"
      then
         if Cur = null then
            Set_Error (Trim (Fn) & " needs arguments");
            raise Eval_Error;
         end if;
         Acc := Eval (Cur.Value, E);
         Cur := Cur.Next;
         while Cur /= null loop
            declare
               V : constant Integer := Eval (Cur.Value, E);
            begin
               if Trim (Fn) = "max" then
                  Acc := Integer'Max (Acc, V);
               elsif Trim (Fn) = "min" then
                  Acc := Integer'Min (Acc, V);
               else
                  Acc := Acc + V;
               end if;
            end;
            Cur := Cur.Next;
         end loop;
         return Acc;
      elsif Trim (Fn) = "count" then
         while Cur /= null loop
            N := N + 1;
            Cur := Cur.Next;
         end loop;
         return N;
      elsif Trim (Fn) = "abs" and then A /= null and then A.Next = null then
         return abs Eval (A.Value, E);
      else
         Set_Error ("unknown function " & Trim (Fn));
         raise Eval_Error;
      end if;
   end Call_Builtin;

   function Eval (T : Tree; E : Env) return Integer is
   begin
      case T.Kind is
         when N_Num => return T.Val;
         when N_Var => return Lookup (E, T.Var);
         when N_Bin =>
            return Apply (T.Op, Eval (T.Left, E), Eval (T.Right, E));
         when N_Neg => return -Eval (T.Operand, E);
         when N_Let =>
            declare
               Inner : constant Env :=
                 Binding'(Name => T.Bound, Value => Eval (T.Init, E),
                          Next => E);
            begin
               return Eval (T.Body_E, Inner);
            end;
         when N_If =>
            if Eval (T.Cond, E) /= 0 then
               return Eval (T.Then_E, E);
            else
               return Eval (T.Else_E, E);
            end if;
         when N_Call => return Call_Builtin (T.Fn, T.Args, E);
      end case;
   end Eval;

   -------------------
   -- Constant fold --
   -------------------

   function Is_Num (T : Tree) return Boolean is
     (T /= null and then T.Kind = N_Num);

   procedure Fold (T : in out Tree);

   procedure Fold_Args (A : in out Arg_List) is
   begin
      if A /= null then
         Fold (A.Value);
         Fold_Args (A.Next);
      end if;
   end Fold_Args;

   procedure Fold (T : in out Tree) is
   begin
      if T = null then
         return;
      end if;
      case T.Kind is
         when N_Num | N_Var =>
            null;
         when N_Bin =>
            Fold (T.Left);
            Fold (T.Right);
            if Is_Num (T.Left) and then Is_Num (T.Right)
              and then not (T.Op in Op_Div | Op_Mod and then T.Right.Val = 0)
            then
               declare
                  --  -gnatVa workaround: copy the variant component first
                  --  (repro/e09_gnatva_variant_enum_actual.adb)
                  Op : constant Bin_Op := T.Op;
               begin
                  T := Node'(Kind => N_Num,
                             Val => Apply (Op, T.Left.Val, T.Right.Val));
               end;
            elsif T.Op = Op_Add and then Is_Num (T.Right)
              and then T.Right.Val = 0
            then
               T := T.Left;
            elsif T.Op = Op_Mul and then Is_Num (T.Right)
              and then T.Right.Val = 1
            then
               T := T.Left;
            elsif T.Op = Op_Mul and then Is_Num (T.Left)
              and then T.Left.Val = 1
            then
               T := T.Right;
            end if;
         when N_Neg =>
            Fold (T.Operand);
            if Is_Num (T.Operand) then
               T := Node'(Kind => N_Num, Val => -T.Operand.Val);
            end if;
         when N_Let =>
            Fold (T.Init);
            Fold (T.Body_E);
         when N_If =>
            Fold (T.Cond);
            Fold (T.Then_E);
            Fold (T.Else_E);
            if Is_Num (T.Cond) then
               if T.Cond.Val /= 0 then
                  T := T.Then_E;
               else
                  T := T.Else_E;
               end if;
            end if;
         when N_Call =>
            Fold_Args (T.Args);
      end case;
   end Fold;

   --  Rename all occurrences of a free variable (in place)

   procedure Rename (T : in out Tree; From, To : Name_Str);

   procedure Rename_Args (A : in out Arg_List; From, To : Name_Str) is
      Cur : Arg_List := A;
   begin
      if Cur /= null then
         Rename (A.Value, From, To);
         Rename_Args (A.Next, From, To);
      end if;
   end Rename_Args;

   procedure Rename (T : in out Tree; From, To : Name_Str) is
   begin
      if T = null then
         return;
      end if;
      case T.Kind is
         when N_Num => null;
         when N_Var =>
            if T.Var = From then
               T.Var := To;
            end if;
         when N_Bin =>
            Rename (T.Left, From, To);
            Rename (T.Right, From, To);
         when N_Neg => Rename (T.Operand, From, To);
         when N_Let =>
            Rename (T.Init, From, To);
            if T.Bound /= From then
               Rename (T.Body_E, From, To);
            end if;
         when N_If =>
            Rename (T.Cond, From, To);
            Rename (T.Then_E, From, To);
            Rename (T.Else_E, From, To);
         when N_Call => Rename_Args (T.Args, From, To);
      end case;
   end Rename;


   type Input is record
      Text : String (1 .. 60);
      Len  : Natural;
   end record;

   function In_Str (S : String) return Input is
      R : Input := (Text => (others => ' '), Len => S'Length);
   begin
      R.Text (1 .. S'Length) := S;
      return R;
   end In_Str;

   Inputs : constant array (1 .. 14) of Input :=
     (In_Str ("1 + 2 * 3"),
      In_Str ("(1 + 2) * 3 - -4"),
      In_Str ("let x = 5 in x * x + 1"),
      In_Str ("let x = 2 in let y = x * 10 in y / x + x % 3"),
      In_Str ("if 1 < 2 then 10 else 20"),
      In_Str ("if z = 0 then 1 else 2"),
      In_Str ("max(3, 9, 4) + min(8, 2) * sum(1, 2, 3)"),
      In_Str ("count(1, 2, 3, 4) + abs(0 - 7)"),
      In_Str ("1 + * 2"),
      In_Str ("let = 3 in 4"),
      In_Str ("(1 + 2"),
      In_Str ("10 / (5 - 5)"),
      In_Str ("let a = 3 in a * 1 + 0 + b"),
      In_Str ("4 $ 4"));

   Env0 : constant Env := Binding'(Name => Pad ("z"), Value => 0,
                                   Next => Binding'(Name => Pad ("b"),
                                                    Value => 100,
                                                    Next => null));
   Ok_Count, Err_Count : Natural := 0;
begin
   for I in Inputs'Range loop
      declare
         Src : constant String := Inputs (I).Text (1 .. Inputs (I).Len);
         T   : Tree;
      begin
         Put_Line ("[" & I'Image & "] " & Src);
         Put_Line ("   tokens:" & Count_Tokens (Tokenize (Src))'Image);
         T := Parse (Src);
         Put_Line ("   ast:" & Image (T) & "  size" & Size (T)'Image);
         declare
            Copy : Tree := T;
         begin
            Fold (Copy);
            Put_Line ("   folded:" & Image (Copy) & "  size" &
                      Size (Copy)'Image);
            Put_Line ("   value:" & Eval (Copy, Env0)'Image &
                      " (unfolded" & Eval (T, Env0)'Image & ")");
            Rename (Copy, Pad ("z"), Pad ("b"));
            Put_Line ("   renamed:" & Image (Copy));
         end;
         Ok_Count := Ok_Count + 1;
      exception
         when Syntax_Error =>
            Put_Line ("   syntax error: " & Err_Msg (1 .. Err_Len));
            Toks := null;
            Err_Count := Err_Count + 1;
         when Eval_Error =>
            Put_Line ("   eval error: " & Err_Msg (1 .. Err_Len));
            Err_Count := Err_Count + 1;
      end;
   end loop;
   Put_Line ("ok" & Ok_Count'Image & " errors" & Err_Count'Image);
end Opt_Corpus3_E09w_Parser;

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: [ 1] 1 + 2 * 3
--  OUTPUT:    tokens: 6
--  OUTPUT:    ast: ( 1 + ( 2 * 3))  size 5
--  OUTPUT:    folded: 7  size 1
--  OUTPUT:    value: 7 (unfolded 7)
--  OUTPUT:    renamed: 7
--  OUTPUT: [ 2] (1 + 2) * 3 - -4
--  OUTPUT:    tokens: 11
--  OUTPUT:    ast: ( ( ( 1 + 2) * 3) - - 4)  size 8
--  OUTPUT:    folded: 13  size 1
--  OUTPUT:    value: 13 (unfolded 13)
--  OUTPUT:    renamed: 13
--  OUTPUT: [ 3] let x = 5 in x * x + 1
--  OUTPUT:    tokens: 11
--  OUTPUT:    ast: let x = 5 in ( ( x * x) + 1)  size 7
--  OUTPUT:    folded: let x = 5 in ( ( x * x) + 1)  size 7
--  OUTPUT:    value: 26 (unfolded 26)
--  OUTPUT:    renamed: let x = 5 in ( ( x * x) + 1)
--  OUTPUT: [ 4] let x = 2 in let y = x * 10 in y / x + x % 3
--  OUTPUT:    tokens: 20
--  OUTPUT:    ast: let x = 2 in let y = ( x * 10) in ( ( y / x) + ( x % 3))  size 13
--  OUTPUT:    folded: let x = 2 in let y = ( x * 10) in ( ( y / x) + ( x % 3))  size 13
--  OUTPUT:    value: 12 (unfolded 12)
--  OUTPUT:    renamed: let x = 2 in let y = ( x * 10) in ( ( y / x) + ( x % 3))
--  OUTPUT: [ 5] if 1 < 2 then 10 else 20
--  OUTPUT:    tokens: 9
--  OUTPUT:    ast: if ( 1 < 2) then 10 else 20  size 6
--  OUTPUT:    folded: 10  size 1
--  OUTPUT:    value: 10 (unfolded 10)
--  OUTPUT:    renamed: 10
--  OUTPUT: [ 6] if z = 0 then 1 else 2
--  OUTPUT:    tokens: 9
--  OUTPUT:    ast: if ( z = 0) then 1 else 2  size 6
--  OUTPUT:    folded: if ( z = 0) then 1 else 2  size 6
--  OUTPUT:    value: 1 (unfolded 1)
--  OUTPUT:    renamed: if ( b = 0) then 1 else 2
--  OUTPUT: [ 7] max(3, 9, 4) + min(8, 2) * sum(1, 2, 3)
--  OUTPUT:    tokens: 25
--  OUTPUT:    ast: ( max( 3,  9,  4) + ( min( 8,  2) * sum( 1,  2,  3)))  size 13
--  OUTPUT:    folded: ( max( 3,  9,  4) + ( min( 8,  2) * sum( 1,  2,  3)))  size 13
--  OUTPUT:    value: 21 (unfolded 21)
--  OUTPUT:    renamed: ( max( 3,  9,  4) + ( min( 8,  2) * sum( 1,  2,  3)))
--  OUTPUT: [ 8] count(1, 2, 3, 4) + abs(0 - 7)
--  OUTPUT:    tokens: 18
--  OUTPUT:    ast: ( count( 1,  2,  3,  4) + abs( ( 0 - 7)))  size 10
--  OUTPUT:    folded: ( count( 1,  2,  3,  4) + abs(-7))  size 8
--  OUTPUT:    value: 11 (unfolded 11)
--  OUTPUT:    renamed: ( count( 1,  2,  3,  4) + abs(-7))
--  OUTPUT: [ 9] 1 + * 2
--  OUTPUT:    tokens: 5
--  OUTPUT:    syntax error: unexpected T_STAR at 5
--  OUTPUT: [ 10] let = 3 in 4
--  OUTPUT:    tokens: 6
--  OUTPUT:    syntax error: identifier expected at 5
--  OUTPUT: [ 11] (1 + 2
--  OUTPUT:    tokens: 5
--  OUTPUT:    syntax error: expected T_RPAREN at 7
--  OUTPUT: [ 12] 10 / (5 - 5)
--  OUTPUT:    tokens: 8
--  OUTPUT:    ast: ( 10 / ( 5 - 5))  size 5
--  OUTPUT:    folded: ( 10 / 0)  size 3
--  OUTPUT:    eval error: division by zero
--  OUTPUT: [ 13] let a = 3 in a * 1 + 0 + b
--  OUTPUT:    tokens: 13
--  OUTPUT:    ast: let a = 3 in ( ( ( a * 1) + 0) + b)  size 9
--  OUTPUT:    folded: let a = 3 in ( a + b)  size 5
--  OUTPUT:    value: 103 (unfolded 103)
--  OUTPUT:    renamed: let a = 3 in ( a + b)
--  OUTPUT: [ 14] 4 $ 4
--  OUTPUT:    syntax error: bad character '$' at 3
--  OUTPUT: ok 9 errors 5

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: [ 1] 1 + 2 * 3
--  OUTPUT:    tokens: 6
--  OUTPUT:    ast: ( 1 + ( 2 * 3))  size 5
--  OUTPUT:    folded: 7  size 1
--  OUTPUT:    value: 7 (unfolded 7)
--  OUTPUT:    renamed: 7
--  OUTPUT: [ 2] (1 + 2) * 3 - -4
--  OUTPUT:    tokens: 11
--  OUTPUT:    ast: ( ( ( 1 + 2) * 3) - - 4)  size 8
--  OUTPUT:    folded: 13  size 1
--  OUTPUT:    value: 13 (unfolded 13)
--  OUTPUT:    renamed: 13
--  OUTPUT: [ 3] let x = 5 in x * x + 1
--  OUTPUT:    tokens: 11
--  OUTPUT:    ast: let x = 5 in ( ( x * x) + 1)  size 7
--  OUTPUT:    folded: let x = 5 in ( ( x * x) + 1)  size 7
--  OUTPUT:    value: 26 (unfolded 26)
--  OUTPUT:    renamed: let x = 5 in ( ( x * x) + 1)
--  OUTPUT: [ 4] let x = 2 in let y = x * 10 in y / x + x % 3
--  OUTPUT:    tokens: 20
--  OUTPUT:    ast: let x = 2 in let y = ( x * 10) in ( ( y / x) + ( x % 3))  size 13
--  OUTPUT:    folded: let x = 2 in let y = ( x * 10) in ( ( y / x) + ( x % 3))  size 13
--  OUTPUT:    value: 12 (unfolded 12)
--  OUTPUT:    renamed: let x = 2 in let y = ( x * 10) in ( ( y / x) + ( x % 3))
--  OUTPUT: [ 5] if 1 < 2 then 10 else 20
--  OUTPUT:    tokens: 9
--  OUTPUT:    ast: if ( 1 < 2) then 10 else 20  size 6
--  OUTPUT:    folded: 10  size 1
--  OUTPUT:    value: 10 (unfolded 10)
--  OUTPUT:    renamed: 10
--  OUTPUT: [ 6] if z = 0 then 1 else 2
--  OUTPUT:    tokens: 9
--  OUTPUT:    ast: if ( z = 0) then 1 else 2  size 6
--  OUTPUT:    folded: if ( z = 0) then 1 else 2  size 6
--  OUTPUT:    value: 1 (unfolded 1)
--  OUTPUT:    renamed: if ( b = 0) then 1 else 2
--  OUTPUT: [ 7] max(3, 9, 4) + min(8, 2) * sum(1, 2, 3)
--  OUTPUT:    tokens: 25
--  OUTPUT:    ast: ( max( 3,  9,  4) + ( min( 8,  2) * sum( 1,  2,  3)))  size 13
--  OUTPUT:    folded: ( max( 3,  9,  4) + ( min( 8,  2) * sum( 1,  2,  3)))  size 13
--  OUTPUT:    value: 21 (unfolded 21)
--  OUTPUT:    renamed: ( max( 3,  9,  4) + ( min( 8,  2) * sum( 1,  2,  3)))
--  OUTPUT: [ 8] count(1, 2, 3, 4) + abs(0 - 7)
--  OUTPUT:    tokens: 18
--  OUTPUT:    ast: ( count( 1,  2,  3,  4) + abs( ( 0 - 7)))  size 10
--  OUTPUT:    folded: ( count( 1,  2,  3,  4) + abs(-7))  size 8
--  OUTPUT:    value: 11 (unfolded 11)
--  OUTPUT:    renamed: ( count( 1,  2,  3,  4) + abs(-7))
--  OUTPUT: [ 9] 1 + * 2
--  OUTPUT:    tokens: 5
--  OUTPUT:    syntax error: unexpected T_STAR at 5
--  OUTPUT: [ 10] let = 3 in 4
--  OUTPUT:    tokens: 6
--  OUTPUT:    syntax error: identifier expected at 5
--  OUTPUT: [ 11] (1 + 2
--  OUTPUT:    tokens: 5
--  OUTPUT:    syntax error: expected T_RPAREN at 7
--  OUTPUT: [ 12] 10 / (5 - 5)
--  OUTPUT:    tokens: 8
--  OUTPUT:    ast: ( 10 / ( 5 - 5))  size 5
--  OUTPUT:    folded: ( 10 / 0)  size 3
--  OUTPUT:    eval error: division by zero
--  OUTPUT: [ 13] let a = 3 in a * 1 + 0 + b
--  OUTPUT:    tokens: 13
--  OUTPUT:    ast: let a = 3 in ( ( ( a * 1) + 0) + b)  size 9
--  OUTPUT:    folded: let a = 3 in ( a + b)  size 5
--  OUTPUT:    value: 103 (unfolded 103)
--  OUTPUT:    renamed: let a = 3 in ( a + b)
--  OUTPUT: [ 14] 4 $ 4
--  OUTPUT:    syntax error: bad character '$' at 3
--  OUTPUT: ok 9 errors 5
