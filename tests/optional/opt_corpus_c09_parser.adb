--  Non-interference corpus (review6/corpus/src/c09_parser.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Recursive descent parser for arithmetic with identifiers and
--  assignments, building an AST of optional nodes (no variant: kind field
--  plus optional children and an optional wrapped name). The parser state
--  is a record holding an optional token list that is consumed with
--  Toks := Toks.Next. An environment list is updated by in out recursion.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C09_Parser is

   type Name_T (L : Natural) is record
      S : String (1 .. L);
   end record;

   type Tok_Kind is (T_Num, T_Id, T_Op, T_LP, T_RP, T_Eq);

   type Token is record
      K    : Tok_Kind;
      Val  : Integer := 0;
      Text : Character := ' ';
      Name : null or Name_T;
      Next : null or Token;
   end record;

   type Node is record
      Op          : Character;          --  '#' number, 'v' var, else op
      Val         : Integer := 0;
      Name        : null or Name_T;
      Left, Right : null or Node;
   end record;

   type Binding is record
      Name  : null or Name_T;
      Value : Integer;
      Next  : null or Binding;
   end record;

   Parse_Error : exception;

   function Lex (S : String) return null or Token is
      I : Positive := S'First;
   begin
      while I <= S'Last and then S (I) = ' ' loop
         I := I + 1;
      end loop;
      if I > S'Last then
         return null;
      end if;
      case S (I) is
         when '0' .. '9' =>
            declare
               J : Positive := I;
            begin
               while J < S'Last and then S (J + 1) in '0' .. '9' loop
                  J := J + 1;
               end loop;
               return Token'(K => T_Num, Val => Integer'Value (S (I .. J)),
                             Next => Lex (S (J + 1 .. S'Last)), others => <>);
            end;
         when 'a' .. 'z' =>
            declare
               J : Positive := I;
            begin
               while J < S'Last and then S (J + 1) in 'a' .. 'z' loop
                  J := J + 1;
               end loop;
               return Token'(K => T_Id, Name => Name_T'(J - I + 1, S (I .. J)),
                             Next => Lex (S (J + 1 .. S'Last)), others => <>);
            end;
         when '(' => return Token'(K => T_LP, Next => Lex (S (I + 1 .. S'Last)), others => <>);
         when ')' => return Token'(K => T_RP, Next => Lex (S (I + 1 .. S'Last)), others => <>);
         when '=' => return Token'(K => T_Eq, Next => Lex (S (I + 1 .. S'Last)), others => <>);
         when others =>
            return Token'(K => T_Op, Text => S (I),
                          Next => Lex (S (I + 1 .. S'Last)), others => <>);
      end case;
   end Lex;

   type Parser is record
      Toks : null or Token;
   end record;

   function Peek_Op (P : Parser; Set : String) return Boolean is
     (P.Toks /= null and then P.Toks.K = T_Op
      and then (for some C of Set => C = P.Toks.Text));

   procedure Advance (P : in out Parser) is
   begin
      P.Toks := P.Toks.Next;
   end Advance;

   function Expr (P : in out Parser) return null or Node;

   function Primary (P : in out Parser) return null or Node is
      Result : null or Node;
   begin
      if P.Toks = null then
         raise Parse_Error with "unexpected end";
      end if;
      case P.Toks.K is
         when T_Num =>
            Result := Node'(Op => '#', Val => P.Toks.Val, others => <>);
            Advance (P);
         when T_Id =>
            Result := Node'(Op => 'v', Name => P.Toks.Name, others => <>);
            Advance (P);
         when T_LP =>
            Advance (P);
            Result := Expr (P);
            if P.Toks = null or else P.Toks.K /= T_RP then
               raise Parse_Error with "missing )";
            end if;
            Advance (P);
         when others =>
            raise Parse_Error with "unexpected token";
      end case;
      return Result;
   end Primary;

   function Term (P : in out Parser) return null or Node is
      Result : null or Node := Primary (P);
   begin
      while Peek_Op (P, "*/") loop
         declare
            Op : constant Character := P.Toks.Text;
         begin
            Advance (P);
            Result := Node'(Op => Op, Left => Result, Right => Primary (P),
                            others => <>);
         end;
      end loop;
      return Result;
   end Term;

   function Expr (P : in out Parser) return null or Node is
      Result : null or Node := Term (P);
   begin
      while Peek_Op (P, "+-") loop
         declare
            Op : constant Character := P.Toks.Text;
         begin
            Advance (P);
            Result := Node'(Op => Op, Left => Result, Right => Term (P),
                            others => <>);
         end;
      end loop;
      return Result;
   end Expr;

   function Lookup (Env : null or Binding; N : String) return Integer is
     (if Env = null then raise Parse_Error with "unbound " & N
      elsif Env.Name.S = N then Env.Value
      else Lookup (Env.Next, N));

   procedure Bind (Env : in out null or Binding; N : String; V : Integer) is
   begin
      if Env = null then
         Env := Binding'(Name => Name_T'(N'Length, N), Value => V, Next => null);
      elsif Env.Name.S = N then
         Env.Value := V;
      else
         Bind (Env.Next, N, V);
      end if;
   end Bind;

   function Eval (T : null or Node; Env : null or Binding) return Integer is
     (case T.Op is
         when '#' => T.Val,
         when 'v' => Lookup (Env, T.Name.S),
         when '+' => Eval (T.Left, Env) + Eval (T.Right, Env),
         when '-' => Eval (T.Left, Env) - Eval (T.Right, Env),
         when '*' => Eval (T.Left, Env) * Eval (T.Right, Env),
         when '/' => Eval (T.Left, Env) / Eval (T.Right, Env),
         when others => raise Parse_Error with "bad op");

   Env : null or Binding;

   procedure Run (Line : String) is
      P    : Parser := (Toks => Lex (Line));
      Tree : null or Node;
   begin
      if P.Toks /= null and then P.Toks.K = T_Id and then P.Toks.Next /= null
        and then P.Toks.Next.K = T_Eq
      then
         declare
            Target : constant String := P.Toks.Name.S;
         begin
            Advance (P);
            Advance (P);
            Tree := Expr (P);
            Bind (Env, Target, Eval (Tree, Env));
            Put_Line (Target & " :=" & Lookup (Env, Target)'Image);
         end;
      else
         Tree := Expr (P);
         Put_Line (Line & " =" & Eval (Tree, Env)'Image);
      end if;
      if P.Toks /= null then
         raise Parse_Error with "trailing input";
      end if;
   exception
      when E : Parse_Error | Constraint_Error =>
         Put_Line ("error in '" & Line & "'");
   end Run;

begin
   Run ("1 + 2 * 3");
   Run ("(1 + 2) * 3");
   Run ("x = 10");
   Run ("y = x * x - 1");
   Run ("x = (y + x) / 3");
   Run ("x * y");
   Run ("z + 1");
   Run ("(1 + 2");
   Run ("1 + 2)");
   Run ("10 / (x - x)");
   Run ("x = x + 1");
   Run ("x");
   Env := Env.Next;
   Run ("y");
   Run ("x");
   Env := null;
end Opt_Corpus_C09_Parser;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: 1 + 2 * 3 = 7
--  OUTPUT: (1 + 2) * 3 = 9
--  OUTPUT: x := 10
--  OUTPUT: y := 99
--  OUTPUT: x := 36
--  OUTPUT: x * y = 3564
--  OUTPUT: error in 'z + 1'
--  OUTPUT: error in '(1 + 2'
--  OUTPUT: 1 + 2) = 3
--  OUTPUT: error in '1 + 2)'
--  OUTPUT: error in '10 / (x - x)'
--  OUTPUT: x := 37
--  OUTPUT: x = 37
--  OUTPUT: y = 99
--  OUTPUT: error in 'x'

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: 1 + 2 * 3 = 7
--  OUTPUT: (1 + 2) * 3 = 9
--  OUTPUT: x := 10
--  OUTPUT: y := 99
--  OUTPUT: x := 36
--  OUTPUT: x * y = 3564
--  OUTPUT: error in 'z + 1'
--  OUTPUT: error in '(1 + 2'
--  OUTPUT: 1 + 2) = 3
--  OUTPUT: error in '1 + 2)'
--  OUTPUT: error in '10 / (x - x)'
--  OUTPUT: x := 37
--  OUTPUT: x = 37
--  OUTPUT: y = 99
--  OUTPUT: error in 'x'

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: 1 + 2 * 3 = 7
--  OUTPUT: (1 + 2) * 3 = 9
--  OUTPUT: x := 10
--  OUTPUT: y := 99
--  OUTPUT: x := 36
--  OUTPUT: x * y = 3564
--  OUTPUT: error in 'z + 1'
--  OUTPUT: error in '(1 + 2'
--  OUTPUT: 1 + 2) = 3
--  OUTPUT: error in '1 + 2)'
--  OUTPUT: error in '10 / (x - x)'
--  OUTPUT: x := 37
--  OUTPUT: x = 37
--  OUTPUT: y = 99
--  OUTPUT: error in 'x'

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: 1 + 2 * 3 = 7
--  OUTPUT: (1 + 2) * 3 = 9
--  OUTPUT: x := 10
--  OUTPUT: y := 99
--  OUTPUT: x := 36
--  OUTPUT: x * y = 3564
--  OUTPUT: error in 'z + 1'
--  OUTPUT: error in '(1 + 2'
--  OUTPUT: 1 + 2) = 3
--  OUTPUT: error in '1 + 2)'
--  OUTPUT: error in '10 / (x - x)'
--  OUTPUT: x := 37
--  OUTPUT: x = 37
--  OUTPUT: y = 99
--  OUTPUT: error in 'x'
