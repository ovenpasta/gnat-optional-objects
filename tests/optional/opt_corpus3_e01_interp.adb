--  Review 8 corpus program (tools/review8/c/src/e01_interp.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Interpreter for a small C-like language: a tokenizer, a recursive
--  descent parser building expression and statement trees (variant records
--  with optional children), a constant folder working in place on the
--  trees, a pretty printer, and a tree-walking evaluator with a call stack
--  of frames (optional linked list) and global variables (optional
--  association list). User functions are kept in an array of optional
--  definitions. Runtime errors are reported through exceptions.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions;

procedure Opt_Corpus3_E01_Interp is

   Max_Name : constant := 8;
   subtype Name_Str is String (1 .. Max_Name);
   Blank : constant Name_Str := (others => ' ');

   function To_Name (S : String) return Name_Str is
      R : Name_Str := Blank;
   begin
      R (1 .. S'Length) := S;
      return R;
   end To_Name;

   function Trim (N : Name_Str) return String is
      L : Natural := N'Last;
   begin
      while L > 0 and then N (L) = ' ' loop
         L := L - 1;
      end loop;
      return N (1 .. L);
   end Trim;

   function Img (I : Integer) return String is
      S : constant String := I'Image;
   begin
      return (if S (S'First) = ' ' then S (S'First + 1 .. S'Last) else S);
   end Img;

   ---------------
   -- The trees --
   ---------------

   type Expr_Kind is (E_Num, E_Var, E_Neg, E_Bin, E_Call, E_Cond);
   type Bin_Op is
     (Op_Add, Op_Sub, Op_Mul, Op_Div, Op_Mod,
      Op_Lt, Op_Le, Op_Gt, Op_Ge, Op_Eq, Op_Ne, Op_And, Op_Or);

   Op_Text : constant array (Bin_Op) of String (1 .. 2) :=
     ("+ ", "- ", "* ", "/ ", "% ", "< ", "<=", "> ", ">=", "==", "!=",
      "&&", "||");

   type Expr;

   type Arg_List is record
      Value : null or Expr;
      Next  : null or Arg_List;
   end record;
   subtype Args_T is null or Arg_List;

   type Expr (Kind : Expr_Kind := E_Num) is record
      case Kind is
         when E_Num =>
            Num : Integer;
         when E_Var =>
            Var : Name_Str;
         when E_Neg =>
            Operand : null or Expr;
         when E_Bin =>
            Op          : Bin_Op;
            Left, Right : null or Expr;
         when E_Call =>
            Callee : Name_Str;
            Args   : Args_T;
         when E_Cond =>
            Test, If_True, If_False : null or Expr;
      end case;
   end record;
   subtype Ex is null or Expr;

   type Stmt_Kind is (S_Assign, S_Print, S_If, S_While, S_Return, S_Block,
                      S_Expr);
   type Stmt;

   type Stmt_List is record
      Item : null or Stmt;
      Next : null or Stmt_List;
   end record;
   subtype Block is null or Stmt_List;

   type Stmt (Kind : Stmt_Kind := S_Expr) is record
      case Kind is
         when S_Assign =>
            Target : Name_Str;
            Value  : Ex;
         when S_Print =>
            Printed : Ex;
         when S_If =>
            Cond           : Ex;
            Then_B, Else_B : Block;
         when S_While =>
            W_Cond : Ex;
            Body_B : Block;
         when S_Return =>
            Result : Ex;
         when S_Block =>
            Inner : Block;
         when S_Expr =>
            E : Ex;
      end case;
   end record;

   type Param_List is record
      Name : Name_Str;
      Next : null or Param_List;
   end record;

   type Func_Def is record
      Name   : Name_Str;
      Arity  : Natural;
      Params : null or Param_List;
      Code   : Block;
   end record;

   Max_Funcs : constant := 12;
   type Func_Table is array (1 .. Max_Funcs) of null or Func_Def;

   ------------------
   -- Environments --
   ------------------

   type Binding is record
      Name  : Name_Str;
      Value : Integer;
      Next  : null or Binding;
   end record;
   subtype Bindings is null or Binding;

   type Frame is record
      Func  : Name_Str;
      Depth : Positive;
      Vars  : Bindings;
      Up    : null or Frame;
   end record;

   Funcs      : Func_Table;
   N_Funcs    : Natural := 0;
   Globals    : Bindings;
   Stack      : null or Frame;
   Main       : Block;
   Steps      : Natural := 0;
   Max_Depth  : Natural := 0;
   Return_Val : Integer := 0;

   Syntax_Error  : exception;
   Runtime_Error : exception;
   Return_Signal : exception;

   ---------------
   -- Tokenizer --
   ---------------

   type Tok_Kind is (T_Num, T_Ident, T_Sym, T_EOF);

   Src     : String (1 .. 4000);
   Src_Len : Natural := 0;
   Pos     : Positive := 1;
   Tok     : Tok_Kind := T_EOF;
   Tok_Txt : Name_Str := Blank;
   Tok_Num : Integer := 0;

   procedure Advance is
   begin
      while Pos <= Src_Len and then Src (Pos) in ' ' | ASCII.LF loop
         Pos := Pos + 1;
      end loop;
      Tok_Txt := Blank;
      if Pos > Src_Len then
         Tok := T_EOF;
         return;
      end if;
      declare
         C : constant Character := Src (Pos);
      begin
         if C in '0' .. '9' then
            Tok := T_Num;
            Tok_Num := 0;
            while Pos <= Src_Len and then Src (Pos) in '0' .. '9' loop
               Tok_Num := Tok_Num * 10
                 + (Character'Pos (Src (Pos)) - Character'Pos ('0'));
               Pos := Pos + 1;
            end loop;
         elsif C in 'a' .. 'z' | 'A' .. 'Z' | '_' then
            Tok := T_Ident;
            declare
               Start : constant Positive := Pos;
            begin
               while Pos <= Src_Len
                 and then Src (Pos) in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9'
                                     | '_'
               loop
                  Pos := Pos + 1;
               end loop;
               Tok_Txt := To_Name (Src (Start .. Pos - 1));
            end;
         else
            Tok := T_Sym;
            if Pos < Src_Len
              and then Src (Pos .. Pos + 1) in "<=" | ">=" | "==" | "!="
                                             | "&&" | "||"
            then
               Tok_Txt := To_Name (Src (Pos .. Pos + 1));
               Pos := Pos + 2;
            else
               Tok_Txt := To_Name (Src (Pos .. Pos));
               Pos := Pos + 1;
            end if;
         end if;
      end;
   end Advance;

   procedure Load (S : String) is
   begin
      Src (1 .. S'Length) := S;
      Src_Len := S'Length;
      Pos := 1;
      Advance;
   end Load;

   function Is_Sym (S : String) return Boolean is
     (Tok = T_Sym and then Trim (Tok_Txt) = S);

   function Is_Word (S : String) return Boolean is
     (Tok = T_Ident and then Trim (Tok_Txt) = S);

   procedure Expect (S : String) is
   begin
      if not Is_Sym (S) then
         raise Syntax_Error with "expected '" & S & "' at" & Pos'Image
           & ", found '" & Trim (Tok_Txt) & "'";
      end if;
      Advance;
   end Expect;

   ------------
   -- Parser --
   ------------

   procedure Append_Arg (A : in out Args_T; E : Ex) is
   begin
      if A = null then
         A := Arg_List'(Value => E, Next => null);
      else
         Append_Arg (A.Next, E);
      end if;
   end Append_Arg;

   procedure Append (B : in out Block; S : Stmt) is
   begin
      if B = null then
         B := Stmt_List'(Item => S, Next => null);
      else
         Append (B.Next, S);
      end if;
   end Append;

   function Parse_Expr return Ex;

   function Parse_Primary return Ex is
   begin
      if Tok = T_Num then
         declare
            V : constant Integer := Tok_Num;
         begin
            Advance;
            return Expr'(Kind => E_Num, Num => V);
         end;
      elsif Tok = T_Ident then
         declare
            N : constant Name_Str := Tok_Txt;
         begin
            Advance;
            if Is_Sym ("(") then
               Advance;
               declare
                  Args : Args_T;
               begin
                  if not Is_Sym (")") then
                     loop
                        Append_Arg (Args, Parse_Expr);
                        exit when not Is_Sym (",");
                        Advance;
                     end loop;
                  end if;
                  Expect (")");
                  return Expr'(Kind => E_Call, Callee => N, Args => Args);
               end;
            end if;
            return Expr'(Kind => E_Var, Var => N);
         end;
      elsif Is_Sym ("(") then
         Advance;
         declare
            E : constant Ex := Parse_Expr;
         begin
            Expect (")");
            return E;
         end;
      else
         raise Syntax_Error with "unexpected '" & Trim (Tok_Txt) & "' at"
           & Pos'Image;
      end if;
   end Parse_Primary;

   function Parse_Unary return Ex is
   begin
      if Is_Sym ("-") then
         Advance;
         return Expr'(Kind => E_Neg, Operand => Parse_Unary);
      end if;
      return Parse_Primary;
   end Parse_Unary;

   function Parse_Term return Ex is
      L  : Ex := Parse_Unary;
      Op : Bin_Op;
   begin
      loop
         if Is_Sym ("*") then
            Op := Op_Mul;
         elsif Is_Sym ("/") then
            Op := Op_Div;
         elsif Is_Sym ("%") then
            Op := Op_Mod;
         else
            exit;
         end if;
         Advance;
         L := Expr'(Kind => E_Bin, Op => Op, Left => L, Right => Parse_Unary);
      end loop;
      return L;
   end Parse_Term;

   function Parse_Sum return Ex is
      L  : Ex := Parse_Term;
      Op : Bin_Op;
   begin
      loop
         if Is_Sym ("+") then
            Op := Op_Add;
         elsif Is_Sym ("-") then
            Op := Op_Sub;
         else
            exit;
         end if;
         Advance;
         L := Expr'(Kind => E_Bin, Op => Op, Left => L, Right => Parse_Term);
      end loop;
      return L;
   end Parse_Sum;

   function Parse_Compare return Ex is
      L  : constant Ex := Parse_Sum;
      Op : Bin_Op;
   begin
      if Is_Sym ("<") then
         Op := Op_Lt;
      elsif Is_Sym ("<=") then
         Op := Op_Le;
      elsif Is_Sym (">") then
         Op := Op_Gt;
      elsif Is_Sym (">=") then
         Op := Op_Ge;
      elsif Is_Sym ("==") then
         Op := Op_Eq;
      elsif Is_Sym ("!=") then
         Op := Op_Ne;
      else
         return L;
      end if;
      Advance;
      return Expr'(Kind => E_Bin, Op => Op, Left => L, Right => Parse_Sum);
   end Parse_Compare;

   function Parse_And return Ex is
      L : Ex := Parse_Compare;
   begin
      while Is_Sym ("&&") loop
         Advance;
         L := Expr'(Kind => E_Bin, Op => Op_And, Left => L,
                    Right => Parse_Compare);
      end loop;
      return L;
   end Parse_And;

   function Parse_Or return Ex is
      L : Ex := Parse_And;
   begin
      while Is_Sym ("||") loop
         Advance;
         L := Expr'(Kind => E_Bin, Op => Op_Or, Left => L,
                    Right => Parse_And);
      end loop;
      return L;
   end Parse_Or;

   function Parse_Expr return Ex is
      C : constant Ex := Parse_Or;
   begin
      if Is_Sym ("?") then
         Advance;
         declare
            A : constant Ex := Parse_Expr;
         begin
            Expect (":");
            return Expr'(Kind => E_Cond, Test => C, If_True => A,
                         If_False => Parse_Expr);
         end;
      end if;
      return C;
   end Parse_Expr;

   function Parse_Block return Block;

   function Parse_Stmt return Stmt is
   begin
      if Is_Word ("print") then
         Advance;
         return S : Stmt (S_Print) do
            S.Printed := Parse_Expr;
            Expect (";");
         end return;
      elsif Is_Word ("return") then
         Advance;
         return S : Stmt (S_Return) do
            S.Result := Parse_Expr;
            Expect (";");
         end return;
      elsif Is_Word ("if") then
         Advance;
         declare
            C : constant Ex := Parse_Expr;
            T : constant Block := Parse_Block;
            E : Block;
         begin
            if Is_Word ("else") then
               Advance;
               if Is_Word ("if") then
                  Append (E, Parse_Stmt);
               else
                  E := Parse_Block;
               end if;
            end if;
            return (Kind => S_If, Cond => C, Then_B => T, Else_B => E);
         end;
      elsif Is_Word ("while") then
         Advance;
         declare
            C : constant Ex := Parse_Expr;
         begin
            return (Kind => S_While, W_Cond => C, Body_B => Parse_Block);
         end;
      elsif Is_Sym ("{") then
         return (Kind => S_Block, Inner => Parse_Block);
      elsif Tok = T_Ident then
         declare
            Save_Pos : constant Positive := Pos;
            Save_Txt : constant Name_Str := Tok_Txt;
         begin
            Advance;
            if Is_Sym ("=") then
               Advance;
               return S : Stmt (S_Assign) do
                  S.Target := Save_Txt;
                  S.Value := Parse_Expr;
                  Expect (";");
               end return;
            end if;
            --  not an assignment: back up and parse an expression
            Pos := Save_Pos - Trim (Save_Txt)'Length;
            Advance;
         end;
      end if;
      return S : Stmt (S_Expr) do
         S.E := Parse_Expr;
         Expect (";");
      end return;
   end Parse_Stmt;

   function Parse_Block return Block is
      B : Block;
   begin
      Expect ("{");
      while not Is_Sym ("}") loop
         if Tok = T_EOF then
            raise Syntax_Error with "unterminated block";
         end if;
         Append (B, Parse_Stmt);
      end loop;
      Advance;
      return B;
   end Parse_Block;

   procedure Parse_Def is
      Name   : Name_Str;
      Params : null or Param_List;
      Arity  : Natural := 0;

      procedure Add_Param (P : in out null or Param_List; N : Name_Str) is
      begin
         if P = null then
            P := Param_List'(Name => N, Next => null);
         else
            Add_Param (P.Next, N);
         end if;
      end Add_Param;
   begin
      Advance;
      if Tok /= T_Ident then
         raise Syntax_Error with "function name expected";
      end if;
      Name := Tok_Txt;
      Advance;
      Expect ("(");
      while Tok = T_Ident loop
         Add_Param (Params, Tok_Txt);
         Arity := Arity + 1;
         Advance;
         exit when not Is_Sym (",");
         Advance;
      end loop;
      Expect (")");
      if N_Funcs = Max_Funcs then
         raise Syntax_Error with "too many functions";
      end if;
      N_Funcs := N_Funcs + 1;
      Funcs (N_Funcs) := Func_Def'(Name => Name, Arity => Arity,
                                   Params => Params, Code => Parse_Block);
   end Parse_Def;

   procedure Parse_Program (Text : String) is
   begin
      Load (Text);
      while Tok /= T_EOF loop
         if Is_Word ("def") then
            Parse_Def;
         else
            Append (Main, Parse_Stmt);
         end if;
      end loop;
   end Parse_Program;

   --------------------
   -- Pretty printer --
   --------------------

   function Image (E : Ex) return String;

   function Args_Image (A : Args_T) return String is
     (if A = null then ""
      elsif A.Next = null then Image (A.Value)
      else Image (A.Value) & ", " & Args_Image (A.Next));

   function Image (E : Ex) return String is
   begin
      if E = null then
         return "<null>";
      end if;
      case E.Kind is
         when E_Num  => return Img (E.Num);
         when E_Var  => return Trim (E.Var);
         when E_Neg  => return "-" & Image (E.Operand);
         when E_Bin  =>
            return "(" & Image (E.Left) & " "
              & Op_Text (E.Op) (1 .. (if Op_Text (E.Op) (2) = ' ' then 1 else 2))
              & " " & Image (E.Right) & ")";
         when E_Call => return Trim (E.Callee) & "(" & Args_Image (E.Args) & ")";
         when E_Cond =>
            return "(" & Image (E.Test) & " ? " & Image (E.If_True) & " : "
              & Image (E.If_False) & ")";
      end case;
   end Image;

   procedure Print_Block (B : Block; Indent : Natural);

   procedure Print_Stmt (S : Stmt; Indent : Natural) is
      Pad : constant String (1 .. Indent) := (others => ' ');
   begin
      case S.Kind is
         when S_Assign =>
            Put_Line (Pad & Trim (S.Target) & " = " & Image (S.Value) & ";");
         when S_Print =>
            Put_Line (Pad & "print " & Image (S.Printed) & ";");
         when S_If =>
            Put_Line (Pad & "if " & Image (S.Cond) & " {");
            Print_Block (S.Then_B, Indent + 2);
            if S.Else_B /= null then
               Put_Line (Pad & "} else {");
               Print_Block (S.Else_B, Indent + 2);
            end if;
            Put_Line (Pad & "}");
         when S_While =>
            Put_Line (Pad & "while " & Image (S.W_Cond) & " {");
            Print_Block (S.Body_B, Indent + 2);
            Put_Line (Pad & "}");
         when S_Return =>
            Put_Line (Pad & "return " & Image (S.Result) & ";");
         when S_Block =>
            Put_Line (Pad & "{");
            Print_Block (S.Inner, Indent + 2);
            Put_Line (Pad & "}");
         when S_Expr =>
            Put_Line (Pad & Image (S.E) & ";");
      end case;
   end Print_Stmt;

   procedure Print_Block (B : Block; Indent : Natural) is
   begin
      if B /= null then
         Print_Stmt (B.Item, Indent);
         Print_Block (B.Next, Indent);
      end if;
   end Print_Block;

   function Count_Nodes (E : Ex) return Natural is
   begin
      if E = null then
         return 0;
      end if;
      case E.Kind is
         when E_Num | E_Var => return 1;
         when E_Neg => return 1 + Count_Nodes (E.Operand);
         when E_Bin => return 1 + Count_Nodes (E.Left) + Count_Nodes (E.Right);
         when E_Call =>
            declare
               N : Natural := 1;
               A : Args_T := E.Args;
            begin
               while A /= null loop
                  N := N + Count_Nodes (A.Value);
                  A := A.Next;
               end loop;
               return N;
            end;
         when E_Cond =>
            return 1 + Count_Nodes (E.Test) + Count_Nodes (E.If_True)
              + Count_Nodes (E.If_False);
      end case;
   end Count_Nodes;

   ----------------
   -- Evaluation --
   ----------------

   function Apply (Op : Bin_Op; L, R : Integer) return Integer is
   begin
      case Op is
         when Op_Add => return L + R;
         when Op_Sub => return L - R;
         when Op_Mul => return L * R;
         when Op_Div | Op_Mod =>
            if R = 0 then
               raise Runtime_Error with "division by zero";
            end if;
            return (if Op = Op_Div then L / R else L mod R);
         when Op_Lt  => return Boolean'Pos (L < R);
         when Op_Le  => return Boolean'Pos (L <= R);
         when Op_Gt  => return Boolean'Pos (L > R);
         when Op_Ge  => return Boolean'Pos (L >= R);
         when Op_Eq  => return Boolean'Pos (L = R);
         when Op_Ne  => return Boolean'Pos (L /= R);
         when Op_And => return Boolean'Pos (L /= 0 and R /= 0);
         when Op_Or  => return Boolean'Pos (L /= 0 or R /= 0);
      end case;
   end Apply;

   function Find (B : Bindings; N : Name_Str; V : out Integer)
                  return Boolean
   is
      Cur : Bindings := B;
   begin
      while Cur /= null loop
         if Cur.Name = N then
            V := Cur.Value;
            return True;
         end if;
         Cur := Cur.Next;
      end loop;
      V := 0;
      return False;
   end Find;

   procedure Set (B : in out Bindings; N : Name_Str; V : Integer) is
   begin
      if B = null then
         B := Binding'(Name => N, Value => V, Next => null);
      elsif B.Name = N then
         B.Value := V;
      else
         Set (B.Next, N, V);
      end if;
   end Set;

   function Get_Var (N : Name_Str) return Integer is
      V : Integer;
   begin
      if Stack /= null and then Find (Stack.Vars, N, V) then
         return V;
      elsif Find (Globals, N, V) then
         return V;
      end if;
      raise Runtime_Error with "undefined variable " & Trim (N);
   end Get_Var;

   procedure Assign (N : Name_Str; V : Integer) is
   begin
      if Stack /= null then
         Set (Stack.Vars, N, V);
      else
         Set (Globals, N, V);
      end if;
   end Assign;

   function Find_Func (N : Name_Str) return Natural is
   begin
      for I in 1 .. N_Funcs loop
         if Funcs (I).Name = N then
            return I;
         end if;
      end loop;
      return 0;
   end Find_Func;

   function Eval (E : Expr) return Integer;
   procedure Exec_Block (B : Block);

   function Arg_Count (A : Args_T) return Natural is
     (if A = null then 0 else 1 + Arg_Count (A.Next));

   function Call (Name : Name_Str; Args : Args_T) return Integer is
      Idx : constant Natural := Find_Func (Name);
   begin
      if Idx = 0 then
         if Trim (Name) = "abs" and then Arg_Count (Args) = 1 then
            return abs Eval (Args.Value);
         elsif Trim (Name) in "max" | "min" and then Arg_Count (Args) = 2 then
            declare
               A : constant Integer := Eval (Args.Value);
               B : constant Integer := Eval (Args.Next.Value);
            begin
               return (if Trim (Name) = "max" then Integer'Max (A, B)
                       else Integer'Min (A, B));
            end;
         end if;
         raise Runtime_Error with "unknown function " & Trim (Name);
      end if;
      if Arg_Count (Args) /= Funcs (Idx).Arity then
         raise Runtime_Error with "wrong number of arguments for "
           & Trim (Name);
      end if;

      declare
         New_Vars : Bindings;
         P        : null or Param_List := Funcs (Idx).Params;
         A        : Args_T := Args;
         D        : constant Positive :=
           (if Stack = null then 1 else Stack.Depth + 1);
      begin
         while P /= null loop
            Set (New_Vars, P.Name, Eval (A.Value));
            P := P.Next;
            A := A.Next;
         end loop;
         if D > 200 then
            raise Runtime_Error with "stack overflow in " & Trim (Name);
         end if;
         Max_Depth := Natural'Max (Max_Depth, D);
         Stack := Frame'(Func => Name, Depth => D, Vars => New_Vars,
                         Up => Stack);
         begin
            Exec_Block (Funcs (Idx).Code);
            Stack := Stack.Up;
            return 0;
         exception
            when Return_Signal =>
               Stack := Stack.Up;
               return Return_Val;
            when others =>
               Stack := Stack.Up;
               raise;
         end;
      end;
   end Call;

   function Eval (E : Expr) return Integer is
   begin
      case E.Kind is
         when E_Num => return E.Num;
         when E_Var => return Get_Var (E.Var);
         when E_Neg => return -Eval (E.Operand);
         when E_Bin =>
            case E.Op is
               when Op_And =>
                  return (if Eval (E.Left) = 0 then 0
                          else Boolean'Pos (Eval (E.Right) /= 0));
               when Op_Or =>
                  return (if Eval (E.Left) /= 0 then 1
                          else Boolean'Pos (Eval (E.Right) /= 0));
               when others =>
                  return Apply (E.Op, Eval (E.Left), Eval (E.Right));
            end case;
         when E_Call => return Call (E.Callee, E.Args);
         when E_Cond =>
            return (if Eval (E.Test) /= 0 then Eval (E.If_True)
                    else Eval (E.If_False));
      end case;
   end Eval;

   procedure Exec (S : Stmt) is
   begin
      Steps := Steps + 1;
      case S.Kind is
         when S_Assign =>
            Assign (S.Target, Eval (S.Value));
         when S_Print =>
            Put_Line ("  out: " & Img (Eval (S.Printed)));
         when S_If =>
            if Eval (S.Cond) /= 0 then
               Exec_Block (S.Then_B);
            else
               Exec_Block (S.Else_B);
            end if;
         when S_While =>
            while Eval (S.W_Cond) /= 0 loop
               Exec_Block (S.Body_B);
            end loop;
         when S_Return =>
            Return_Val := Eval (S.Result);
            raise Return_Signal;
         when S_Block =>
            Exec_Block (S.Inner);
         when S_Expr =>
            declare
               Ignore : constant Integer := Eval (S.E);
            begin
               null;
            end;
      end case;
   end Exec;

   procedure Exec_Block (B : Block) is
   begin
      if B /= null then
         Exec (B.Item);
         Exec_Block (B.Next);
      end if;
   end Exec_Block;

   -------------------
   -- Constant fold --
   -------------------

   Folds : Natural := 0;

   procedure Fold (E : in out Ex);

   procedure Fold_Args (A : in out Args_T) is
   begin
      if A /= null then
         Fold (A.Value);
         Fold_Args (A.Next);
      end if;
   end Fold_Args;

   procedure Fold (E : in out Ex) is
   begin
      if E = null then
         return;
      end if;
      case E.Kind is
         when E_Num | E_Var =>
            null;
         when E_Neg =>
            Fold (E.Operand);
            if E.Operand.Kind = E_Num then
               E := Expr'(Kind => E_Num, Num => -E.Operand.Num);
               Folds := Folds + 1;
            end if;
         when E_Bin =>
            Fold (E.Left);
            Fold (E.Right);
            if E.Left.Kind = E_Num and then E.Right.Kind = E_Num
              and then not (E.Op in Op_Div | Op_Mod and then E.Right.Num = 0)
            then
               E := Expr'(Kind => E_Num,
                          Num  => Apply (E.Op, E.Left.Num, E.Right.Num));
               Folds := Folds + 1;
            elsif E.Op = Op_Mul and then E.Right.Kind = E_Num
              and then E.Right.Num = 1
            then
               E := E.Left;
               Folds := Folds + 1;
            elsif E.Op = Op_Add and then E.Left.Kind = E_Num
              and then E.Left.Num = 0
            then
               E := E.Right;
               Folds := Folds + 1;
            end if;
         when E_Call =>
            Fold_Args (E.Args);
         when E_Cond =>
            Fold (E.Test);
            Fold (E.If_True);
            Fold (E.If_False);
            if E.Test.Kind = E_Num then
               if E.Test.Num /= 0 then
                  E := E.If_True;
               else
                  E := E.If_False;
               end if;
               Folds := Folds + 1;
            end if;
      end case;
   end Fold;

   procedure Fold_Block (B : in out Block);

   procedure Fold_Stmt (S : in out null or Stmt) is
   begin
      case S.Kind is
         when S_Assign => Fold (S.Value);
         when S_Print  => Fold (S.Printed);
         when S_If     =>
            Fold (S.Cond);
            Fold_Block (S.Then_B);
            Fold_Block (S.Else_B);
         when S_While  =>
            Fold (S.W_Cond);
            Fold_Block (S.Body_B);
         when S_Return => Fold (S.Result);
         when S_Block  => Fold_Block (S.Inner);
         when S_Expr   => Fold (S.E);
      end case;
   end Fold_Stmt;

   procedure Fold_Block (B : in out Block) is
   begin
      if B /= null then
         Fold_Stmt (B.Item);
         Fold_Block (B.Next);
      end if;
   end Fold_Block;

   -------------
   -- Drivers --
   -------------

   procedure Reset is
   begin
      Funcs := (others => null);
      N_Funcs := 0;
      Globals := null;
      Stack := null;
      Main := null;
      Steps := 0;
      Max_Depth := 0;
   end Reset;

   procedure Run_Main (Title : String) is
   begin
      Put_Line ("run " & Title & ":");
      Steps := 0;
      Max_Depth := 0;
      Exec_Block (Main);
      Put_Line ("  steps" & Steps'Image & ", max depth" & Max_Depth'Image);
   exception
      when X : Runtime_Error =>
         Put_Line ("  runtime error: " & Ada.Exceptions.Exception_Message (X));
         Stack := null;
      when Return_Signal =>
         Put_Line ("  return at top level:" & Return_Val'Image);
   end Run_Main;

   procedure Run_Text (Title, Text : String) is
   begin
      Reset;
      Parse_Program (Text);
      Run_Main (Title);
   exception
      when X : Syntax_Error =>
         Put_Line ("run " & Title & ": syntax error: "
                   & Ada.Exceptions.Exception_Message (X));
   end Run_Text;

   LF : constant Character := ASCII.LF;

   Program_1 : constant String :=
     "def fact(n) { if n <= 1 { return 1; } return n * fact(n - 1); }" & LF
     & "def fib(n) { if n < 2 { return n; } return fib(n-1) + fib(n-2); }"
     & LF
     & "def gcd(a, b) { while b != 0 { t = b; b = a % b; a = t; } return a; }"
     & LF
     & "def collatz(n) { steps = 0; while n != 1 { if n % 2 == 0 "
     & "{ n = n / 2; } else { n = 3 * n + 1; } steps = steps + 1; } "
     & "return steps; }" & LF
     & "def sumto(n) { s = 0; i = 1; while i <= n { s = s + i; i = i + 1; }"
     & " return s; }" & LF
     & "def ack(m, n) { if m == 0 { return n + 1; } if n == 0 "
     & "{ return ack(m - 1, 1); } return ack(m - 1, ack(m, n - 1)); }" & LF
     & "def isprime(n) { if n < 2 { return 0; } d = 2; while d * d <= n "
     & "{ if n % d == 0 { return 0; } d = d + 1; } return 1; }" & LF
     & "def sign(x) { if x < 0 { return -1; } else if x == 0 { return 0; }"
     & " else { return 1; } }" & LF
     & "x = 10;" & LF
     & "print fact(x / 2) + 0;" & LF
     & "print fib(12);" & LF
     & "print gcd(1071, 462);" & LF
     & "print collatz(27);" & LF
     & "print sumto(2 * 50);" & LF
     & "print ack(2, 3);" & LF
     & "count = 0; k = 2; while k < 50 { count = count + isprime(k); "
     & "k = k + 1; }" & LF
     & "print count;" & LF
     & "print max(3 * 4, 2 + 9) > 11 ? abs(0 - 7) : 0;" & LF
     & "print (1 + 2) * (3 + 4) - 1 * x;" & LF
     & "print sign(-5) + sign(0) * 10 + sign(x) * 100;" & LF
     & "{ y = 2 * 3 + 4 * (5 - 5) + x * 1; print y; }" & LF
     & "print 0 + (1 == 1 ? x : 99) * 1;" & LF;

   Program_2 : constant String :=
     "def f(a) { return a / (a - 3); }" & LF
     & "print f(6);" & LF
     & "print f(3);" & LF
     & "print 1;" & LF;

   Program_3 : constant String :=
     "def loop(n) { return loop(n + 1); }" & LF
     & "print zz + 1;" & LF;

   Program_4 : constant String :=
     "def g(a, b) { return a + b; }" & LF
     & "print g(1);" & LF;

   Program_5 : constant String :=
     "print 1 + ;" & LF;

   Program_6 : constant String :=
     "def r(n) { return r(n + 1); }" & LF
     & "print r(0);" & LF;

begin
   Reset;
   Parse_Program (Program_1);
   Put_Line ("functions:" & N_Funcs'Image);
   for I in 1 .. N_Funcs loop
      Put ("def " & Trim (Funcs (I).Name) & " /" & Funcs (I).Arity'Image);
      New_Line;
   end loop;
   Put_Line ("body of fact:");
   Print_Block (Funcs (1).Code, 2);
   Put_Line ("main:");
   Print_Block (Main, 2);
   Run_Main ("original");

   declare
      Saved : constant Block := Main;
      Saved_Funcs : constant Func_Table := Funcs;
   begin
      Folds := 0;
      Fold_Block (Main);
      for I in 1 .. N_Funcs loop
         Fold_Block (Funcs (I).Code);
      end loop;
      Put_Line ("folds:" & Folds'Image);
      Put_Line ("main after folding:");
      Print_Block (Main, 2);
      Put_Line ("main changed: " & Boolean'Image (Saved /= Main)
                & ", funcs changed: " & Boolean'Image (Saved_Funcs /= Funcs));
      Run_Main ("folded");
      Main := Saved;
      Run_Main ("restored");
   end;

   declare
      E : Ex;
   begin
      Load ("2 * 3 + 4 * (5 - 5) + y * 1 - -(3)");
      E := Parse_Expr;
      Put_Line ("expr: " & Image (E) & " nodes" & Count_Nodes (E)'Image);
      Fold (E);
      Put_Line ("folded: " & Image (E) & " nodes" & Count_Nodes (E)'Image);
      Load ("(1 < 2 && 3 > 4) || 0 ? f(1 + 1, g(2 * 2)) : -h()");
      E := Parse_Expr;
      Put_Line ("expr: " & Image (E));
      Fold (E);
      Put_Line ("folded: " & Image (E));
   end;

   Run_Text ("program 2", Program_2);
   Run_Text ("program 3", Program_3);
   Run_Text ("program 4", Program_4);
   Run_Text ("program 5", Program_5);
   Run_Text ("program 6", Program_6);
   Put_Line ("globals empty after reset: "
             & Boolean'Image (Globals = null or else Stack = null));
end Opt_Corpus3_E01_Interp;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: functions: 8
--  OUTPUT: def fact / 1
--  OUTPUT: def fib / 1
--  OUTPUT: def gcd / 2
--  OUTPUT: def collatz / 1
--  OUTPUT: def sumto / 1
--  OUTPUT: def ack / 2
--  OUTPUT: def isprime / 1
--  OUTPUT: def sign / 1
--  OUTPUT: body of fact:
--  OUTPUT:   if (n <= 1) {
--  OUTPUT:     return 1;
--  OUTPUT:   }
--  OUTPUT:   return (n * fact((n - 1)));
--  OUTPUT: main:
--  OUTPUT:   x = 10;
--  OUTPUT:   print (fact((x / 2)) + 0);
--  OUTPUT:   print fib(12);
--  OUTPUT:   print gcd(1071, 462);
--  OUTPUT:   print collatz(27);
--  OUTPUT:   print sumto((2 * 50));
--  OUTPUT:   print ack(2, 3);
--  OUTPUT:   count = 0;
--  OUTPUT:   k = 2;
--  OUTPUT:   while (k < 50) {
--  OUTPUT:     count = (count + isprime(k));
--  OUTPUT:     k = (k + 1);
--  OUTPUT:   }
--  OUTPUT:   print count;
--  OUTPUT:   print ((max((3 * 4), (2 + 9)) > 11) ? abs((0 - 7)) : 0);
--  OUTPUT:   print (((1 + 2) * (3 + 4)) - (1 * x));
--  OUTPUT:   print ((sign(-5) + (sign(0) * 10)) + (sign(x) * 100));
--  OUTPUT:   {
--  OUTPUT:     y = (((2 * 3) + (4 * (5 - 5))) + (x * 1));
--  OUTPUT:     print y;
--  OUTPUT:   }
--  OUTPUT:   print (0 + (((1 == 1) ? x : 99) * 1));
--  OUTPUT: run original:
--  OUTPUT:   out: 120
--  OUTPUT:   out: 144
--  OUTPUT:   out: 21
--  OUTPUT:   out: 111
--  OUTPUT:   out: 5050
--  OUTPUT:   out: 9
--  OUTPUT:   out: 15
--  OUTPUT:   out: 7
--  OUTPUT:   out: 11
--  OUTPUT:   out: 99
--  OUTPUT:   out: 16
--  OUTPUT:   out: 10
--  OUTPUT:   steps 2072, max depth 12
--  OUTPUT: folds: 18
--  OUTPUT: main after folding:
--  OUTPUT:   x = 10;
--  OUTPUT:   print (fact((x / 2)) + 0);
--  OUTPUT:   print fib(12);
--  OUTPUT:   print gcd(1071, 462);
--  OUTPUT:   print collatz(27);
--  OUTPUT:   print sumto(100);
--  OUTPUT:   print ack(2, 3);
--  OUTPUT:   count = 0;
--  OUTPUT:   k = 2;
--  OUTPUT:   while (k < 50) {
--  OUTPUT:     count = (count + isprime(k));
--  OUTPUT:     k = (k + 1);
--  OUTPUT:   }
--  OUTPUT:   print count;
--  OUTPUT:   print ((max(12, 11) > 11) ? abs(-7) : 0);
--  OUTPUT:   print (21 - (1 * x));
--  OUTPUT:   print ((sign(-5) + (sign(0) * 10)) + (sign(x) * 100));
--  OUTPUT:   {
--  OUTPUT:     y = (6 + x);
--  OUTPUT:     print y;
--  OUTPUT:   }
--  OUTPUT:   print x;
--  OUTPUT: main changed: TRUE, funcs changed: TRUE
--  OUTPUT: run folded:
--  OUTPUT:   out: 120
--  OUTPUT:   out: 144
--  OUTPUT:   out: 21
--  OUTPUT:   out: 111
--  OUTPUT:   out: 5050
--  OUTPUT:   out: 9
--  OUTPUT:   out: 15
--  OUTPUT:   out: 7
--  OUTPUT:   out: 11
--  OUTPUT:   out: 99
--  OUTPUT:   out: 16
--  OUTPUT:   out: 10
--  OUTPUT:   steps 2072, max depth 12
--  OUTPUT: run restored:
--  OUTPUT:   out: 120
--  OUTPUT:   out: 144
--  OUTPUT:   out: 21
--  OUTPUT:   out: 111
--  OUTPUT:   out: 5050
--  OUTPUT:   out: 9
--  OUTPUT:   out: 15
--  OUTPUT:   out: 7
--  OUTPUT:   out: 11
--  OUTPUT:   out: 99
--  OUTPUT:   out: 16
--  OUTPUT:   out: 10
--  OUTPUT:   steps 2072, max depth 12
--  OUTPUT: expr: ((((2 * 3) + (4 * (5 - 5))) + (y * 1)) - -3) nodes 16
--  OUTPUT: folded: ((6 + y) - -3) nodes 5
--  OUTPUT: expr: ((((1 < 2) && (3 > 4)) || 0) ? f((1 + 1), g((2 * 2))) : -h())
--  OUTPUT: folded: -h()
--  OUTPUT: run program 2:
--  OUTPUT:   out: 2
--  OUTPUT:   runtime error: division by zero
--  OUTPUT: run program 3:
--  OUTPUT:   runtime error: undefined variable zz
--  OUTPUT: run program 4:
--  OUTPUT:   runtime error: wrong number of arguments for g
--  OUTPUT: run program 5: syntax error: unexpected ';' at 12
--  OUTPUT: run program 6:
--  OUTPUT:   runtime error: stack overflow in r
--  OUTPUT: globals empty after reset: TRUE

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: functions: 8
--  OUTPUT: def fact / 1
--  OUTPUT: def fib / 1
--  OUTPUT: def gcd / 2
--  OUTPUT: def collatz / 1
--  OUTPUT: def sumto / 1
--  OUTPUT: def ack / 2
--  OUTPUT: def isprime / 1
--  OUTPUT: def sign / 1
--  OUTPUT: body of fact:
--  OUTPUT:   if (n <= 1) {
--  OUTPUT:     return 1;
--  OUTPUT:   }
--  OUTPUT:   return (n * fact((n - 1)));
--  OUTPUT: main:
--  OUTPUT:   x = 10;
--  OUTPUT:   print (fact((x / 2)) + 0);
--  OUTPUT:   print fib(12);
--  OUTPUT:   print gcd(1071, 462);
--  OUTPUT:   print collatz(27);
--  OUTPUT:   print sumto((2 * 50));
--  OUTPUT:   print ack(2, 3);
--  OUTPUT:   count = 0;
--  OUTPUT:   k = 2;
--  OUTPUT:   while (k < 50) {
--  OUTPUT:     count = (count + isprime(k));
--  OUTPUT:     k = (k + 1);
--  OUTPUT:   }
--  OUTPUT:   print count;
--  OUTPUT:   print ((max((3 * 4), (2 + 9)) > 11) ? abs((0 - 7)) : 0);
--  OUTPUT:   print (((1 + 2) * (3 + 4)) - (1 * x));
--  OUTPUT:   print ((sign(-5) + (sign(0) * 10)) + (sign(x) * 100));
--  OUTPUT:   {
--  OUTPUT:     y = (((2 * 3) + (4 * (5 - 5))) + (x * 1));
--  OUTPUT:     print y;
--  OUTPUT:   }
--  OUTPUT:   print (0 + (((1 == 1) ? x : 99) * 1));
--  OUTPUT: run original:
--  OUTPUT:   out: 120
--  OUTPUT:   out: 144
--  OUTPUT:   out: 21
--  OUTPUT:   out: 111
--  OUTPUT:   out: 5050
--  OUTPUT:   out: 9
--  OUTPUT:   out: 15
--  OUTPUT:   out: 7
--  OUTPUT:   out: 11
--  OUTPUT:   out: 99
--  OUTPUT:   out: 16
--  OUTPUT:   out: 10
--  OUTPUT:   steps 2072, max depth 12
--  OUTPUT: folds: 18
--  OUTPUT: main after folding:
--  OUTPUT:   x = 10;
--  OUTPUT:   print (fact((x / 2)) + 0);
--  OUTPUT:   print fib(12);
--  OUTPUT:   print gcd(1071, 462);
--  OUTPUT:   print collatz(27);
--  OUTPUT:   print sumto(100);
--  OUTPUT:   print ack(2, 3);
--  OUTPUT:   count = 0;
--  OUTPUT:   k = 2;
--  OUTPUT:   while (k < 50) {
--  OUTPUT:     count = (count + isprime(k));
--  OUTPUT:     k = (k + 1);
--  OUTPUT:   }
--  OUTPUT:   print count;
--  OUTPUT:   print ((max(12, 11) > 11) ? abs(-7) : 0);
--  OUTPUT:   print (21 - (1 * x));
--  OUTPUT:   print ((sign(-5) + (sign(0) * 10)) + (sign(x) * 100));
--  OUTPUT:   {
--  OUTPUT:     y = (6 + x);
--  OUTPUT:     print y;
--  OUTPUT:   }
--  OUTPUT:   print x;
--  OUTPUT: main changed: TRUE, funcs changed: TRUE
--  OUTPUT: run folded:
--  OUTPUT:   out: 120
--  OUTPUT:   out: 144
--  OUTPUT:   out: 21
--  OUTPUT:   out: 111
--  OUTPUT:   out: 5050
--  OUTPUT:   out: 9
--  OUTPUT:   out: 15
--  OUTPUT:   out: 7
--  OUTPUT:   out: 11
--  OUTPUT:   out: 99
--  OUTPUT:   out: 16
--  OUTPUT:   out: 10
--  OUTPUT:   steps 2072, max depth 12
--  OUTPUT: run restored:
--  OUTPUT:   out: 120
--  OUTPUT:   out: 144
--  OUTPUT:   out: 21
--  OUTPUT:   out: 111
--  OUTPUT:   out: 5050
--  OUTPUT:   out: 9
--  OUTPUT:   out: 15
--  OUTPUT:   out: 7
--  OUTPUT:   out: 11
--  OUTPUT:   out: 99
--  OUTPUT:   out: 16
--  OUTPUT:   out: 10
--  OUTPUT:   steps 2072, max depth 12
--  OUTPUT: expr: ((((2 * 3) + (4 * (5 - 5))) + (y * 1)) - -3) nodes 16
--  OUTPUT: folded: ((6 + y) - -3) nodes 5
--  OUTPUT: expr: ((((1 < 2) && (3 > 4)) || 0) ? f((1 + 1), g((2 * 2))) : -h())
--  OUTPUT: folded: -h()
--  OUTPUT: run program 2:
--  OUTPUT:   out: 2
--  OUTPUT:   runtime error: division by zero
--  OUTPUT: run program 3:
--  OUTPUT:   runtime error: undefined variable zz
--  OUTPUT: run program 4:
--  OUTPUT:   runtime error: wrong number of arguments for g
--  OUTPUT: run program 5: syntax error: unexpected ';' at 12
--  OUTPUT: run program 6:
--  OUTPUT:   runtime error: stack overflow in r
--  OUTPUT: globals empty after reset: TRUE
