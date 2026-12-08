--  Corpus 2 (tools/review7/c/src/d10_parser.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Recursive-descent parser for arithmetic with variables, unary minus,
--  parentheses, function calls max(a,b) and a ternary "c ? a : b"; builds
--  a syntax tree of optionals (left/right/third children), reports syntax
--  errors through an exception, pretty-prints with minimal parentheses,
--  evaluates under an environment, and computes tree metrics.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D10_Parser is

   type Kind is (Num, Var, Neg, Bin, Max, Cond);

   type Node is record
      K      : Kind;
      Value  : Integer := 0;
      Name   : Character := ' ';
      Op     : Character := ' ';
      A, B, C : null or Node;
   end record;
   subtype Tree is null or Node;

   Syntax_Error : exception;

   Src : String (1 .. 120);
   Len : Natural := 0;
   Pos : Positive := 1;

   procedure Load (S : String) is
   begin
      Len := S'Length;
      Src (1 .. Len) := S;
      Pos := 1;
   end Load;

   function Peek return Character is
   begin
      while Pos <= Len and then Src (Pos) = ' ' loop
         Pos := Pos + 1;
      end loop;
      return (if Pos > Len then ASCII.NUL else Src (Pos));
   end Peek;

   procedure Expect (C : Character) is
   begin
      if Peek /= C then
         raise Syntax_Error with "expected '" & C & "' at" & Pos'Image;
      end if;
      Pos := Pos + 1;
   end Expect;

   function Parse_Expr return Tree;

   function Parse_Primary return Tree is
      C : constant Character := Peek;
   begin
      case C is
         when '0' .. '9' =>
            declare
               V : Integer := 0;
            begin
               while Pos <= Len and then Src (Pos) in '0' .. '9' loop
                  V := V * 10 + Character'Pos (Src (Pos)) - Character'Pos ('0');
                  Pos := Pos + 1;
               end loop;
               return Node'(K => Num, Value => V, others => <>);
            end;
         when 'a' .. 'z' =>
            Pos := Pos + 1;
            if C = 'm' and then Peek = '(' then
               Expect ('(');
               return T : Tree := Node'(K => Max, others => <>) do
                  T.A := Parse_Expr;
                  Expect (',');
                  T.B := Parse_Expr;
                  Expect (')');
               end return;
            end if;
            return Node'(K => Var, Name => C, others => <>);
         when '-' =>
            Pos := Pos + 1;
            return Node'(K => Neg, A => Parse_Primary, others => <>);
         when '(' =>
            Pos := Pos + 1;
            declare
               T : constant Tree := Parse_Expr;
            begin
               Expect (')');
               return T;
            end;
         when others =>
            raise Syntax_Error with "unexpected '" & C & "' at" & Pos'Image;
      end case;
   end Parse_Primary;

   function Parse_Term return Tree is
      T : Tree := Parse_Primary;
   begin
      while Peek in '*' | '/' | '%' loop
         declare
            Op : constant Character := Peek;
         begin
            Pos := Pos + 1;
            T := Node'(K => Bin, Op => Op, A => T, B => Parse_Primary, others => <>);
         end;
      end loop;
      return T;
   end Parse_Term;

   function Parse_Sum return Tree is
      T : Tree := Parse_Term;
   begin
      while Peek in '+' | '-' loop
         declare
            Op : constant Character := Peek;
         begin
            Pos := Pos + 1;
            T := Node'(K => Bin, Op => Op, A => T, B => Parse_Term, others => <>);
         end;
      end loop;
      return T;
   end Parse_Sum;

   function Parse_Expr return Tree is
      T : Tree := Parse_Sum;
   begin
      if Peek = '?' then
         Pos := Pos + 1;
         T := Node'(K => Cond, A => T, others => <>);
         T.B := Parse_Expr;
         Expect (':');
         T.C := Parse_Expr;
      end if;
      return T;
   end Parse_Expr;

   function Parse (S : String) return Tree is
   begin
      Load (S);
      return T : constant Tree := Parse_Expr do
         if Peek /= ASCII.NUL then
            raise Syntax_Error with "trailing input at" & Pos'Image;
         end if;
      end return;
   end Parse;

   type Env is array (Character range 'a' .. 'z') of Integer;

   function Eval (T : Tree; E : Env) return Integer is
     (case T.K is
         when Num  => T.Value,
         when Var  => E (T.Name),
         when Neg  => -Eval (T.A, E),
         when Max  => Integer'Max (Eval (T.A, E), Eval (T.B, E)),
         when Cond => (if Eval (T.A, E) /= 0 then Eval (T.B, E) else Eval (T.C, E)),
         when Bin  =>
           (declare
               L : constant Integer := Eval (T.A, E);
               R : constant Integer := Eval (T.B, E);
            begin
              (case T.Op is
                 when '+' => L + R,
                 when '-' => L - R,
                 when '*' => L * R,
                 when '/' => L / R,
                 when others => L mod R)));

   function Prec (T : Tree) return Natural is
     (case T.K is
         when Bin => (if T.Op in '+' | '-' then 1 else 2),
         when Cond => 0,
         when others => 3);

   function Image (T : Tree) return String is
     (case T.K is
         when Num  => T.Value'Image (2 .. T.Value'Image'Last),
         when Var  => (1 => T.Name),
         when Neg  => "-" & (if Prec (T.A) < 3 then "(" & Image (T.A) & ")" else Image (T.A)),
         when Max  => "m(" & Image (T.A) & "," & Image (T.B) & ")",
         when Cond => Image (T.A) & "?" & Image (T.B) & ":" & Image (T.C),
         when Bin  =>
           (if Prec (T.A) < Prec (T) then "(" & Image (T.A) & ")" else Image (T.A))
           & T.Op
           & (if Prec (T.B) <= Prec (T) and then T.B.K /= Num and then T.B.K /= Var
              then "(" & Image (T.B) & ")" else Image (T.B)));

   function Depth (T : Tree) return Natural is
     (if T = null then 0
      else 1 + Natural'Max (Depth (T.A), Natural'Max (Depth (T.B), Depth (T.C))));

   function Nodes (T : Tree) return Natural is
     (if T = null then 0 else 1 + Nodes (T.A) + Nodes (T.B) + Nodes (T.C));

   type Case_Array is array (Positive range <>) of String (1 .. 40);
   Cases : constant Case_Array :=
     ("1 + 2 * 3                               ",
      "(1 + 2) * 3                             ",
      "x * x - 4 * y                           ",
      "m(x, m(y, 10)) % 7                      ",
      "x - (y - z) - (x - y)                   ",
      "-(x + 1) * -y                           ",
      "x ? y + 1 : z ? 2 : 3                   ",
      "((((((x))))))                           ",
      "1 + * 2                                 ",
      "m(1 2)                                  ",
      "(x + y                                  ",
      "100 / (x - 3) + 8 % 3                   ");

   E : Env := (others => 0);
   Last : Tree;
begin
   E ('x') := 5;
   E ('y') := -2;
   E ('z') := 0;
   for S of Cases loop
      begin
         declare
            T : constant Tree := Parse (S);
         begin
            Put_Line (Image (T) & " =" & Eval (T, E)'Image & "  depth"
                      & Depth (T)'Image & " nodes" & Nodes (T)'Image);
            if Last = null or else Nodes (T) > Nodes (Last) then
               Last := T;
            end if;
         end;
      exception
         when X : Syntax_Error =>
            Put_Line ("syntax error in """ & S (1 .. 10) & "..."": "
                      & (if Pos > 0 then "pos" & Pos'Image else ""));
      end;
   end loop;
   Put_Line ("largest: " & Image (Last));
   --  reparse the printed form: must give the same image and value
   declare
      Again : constant Tree := Parse (Image (Last));
   begin
      Put_Line ("roundtrip " & Boolean'Image (Image (Again) = Image (Last)
                and then Eval (Again, E) = Eval (Last, E)));
   end;
   Last.A := Last.B;
   Put_Line ("edited: " & Image (Last));
end Opt_Corpus2_D10_Parser;

--  No VALGRIND: valgrind reports 40 bytes in 1 block definitely lost (an optional
--  object of a declare expression initialized by a conditional
--  expression is never released), at -O0 and -O2 and with -gnatp as
--  well (tools/review7/c/repro/a_declexpr_cond_leak.adb);
--  unrelated to the interference check.

--  TEST: run -gnatX0
--  OUTPUT: 1+2*3 = 7  depth 3 nodes 5
--  OUTPUT: (1+2)*3 = 9  depth 3 nodes 5
--  OUTPUT: x*x-4*y = 33  depth 3 nodes 7
--  OUTPUT: m(x,m(y,10))%7 = 3  depth 4 nodes 7
--  OUTPUT: x-(y-z)-(x-y) = 0  depth 4 nodes 9
--  OUTPUT: -(x+1)*-y =-12  depth 4 nodes 7
--  OUTPUT: x?y+1:z?2:3 =-1  depth 3 nodes 9
--  OUTPUT: x = 5  depth 1 nodes 1
--  OUTPUT: syntax error in "1 + * 2   ...": pos 5
--  OUTPUT: syntax error in "m(1 2)    ...": pos 5
--  OUTPUT: syntax error in "(x + y    ...": pos 41
--  OUTPUT: 100/(x-3)+8%3 = 52  depth 4 nodes 9
--  OUTPUT: largest: x-(y-z)-(x-y)
--  OUTPUT: roundtrip TRUE
--  OUTPUT: edited: x-y-(x-y)

--  TEST: run -gnatX0 -O2
--  OUTPUT: 1+2*3 = 7  depth 3 nodes 5
--  OUTPUT: (1+2)*3 = 9  depth 3 nodes 5
--  OUTPUT: x*x-4*y = 33  depth 3 nodes 7
--  OUTPUT: m(x,m(y,10))%7 = 3  depth 4 nodes 7
--  OUTPUT: x-(y-z)-(x-y) = 0  depth 4 nodes 9
--  OUTPUT: -(x+1)*-y =-12  depth 4 nodes 7
--  OUTPUT: x?y+1:z?2:3 =-1  depth 3 nodes 9
--  OUTPUT: x = 5  depth 1 nodes 1
--  OUTPUT: syntax error in "1 + * 2   ...": pos 5
--  OUTPUT: syntax error in "m(1 2)    ...": pos 5
--  OUTPUT: syntax error in "(x + y    ...": pos 41
--  OUTPUT: 100/(x-3)+8%3 = 52  depth 4 nodes 9
--  OUTPUT: largest: x-(y-z)-(x-y)
--  OUTPUT: roundtrip TRUE
--  OUTPUT: edited: x-y-(x-y)

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: 1+2*3 = 7  depth 3 nodes 5
--  OUTPUT: (1+2)*3 = 9  depth 3 nodes 5
--  OUTPUT: x*x-4*y = 33  depth 3 nodes 7
--  OUTPUT: m(x,m(y,10))%7 = 3  depth 4 nodes 7
--  OUTPUT: x-(y-z)-(x-y) = 0  depth 4 nodes 9
--  OUTPUT: -(x+1)*-y =-12  depth 4 nodes 7
--  OUTPUT: x?y+1:z?2:3 =-1  depth 3 nodes 9
--  OUTPUT: x = 5  depth 1 nodes 1
--  OUTPUT: syntax error in "1 + * 2   ...": pos 5
--  OUTPUT: syntax error in "m(1 2)    ...": pos 5
--  OUTPUT: syntax error in "(x + y    ...": pos 41
--  OUTPUT: 100/(x-3)+8%3 = 52  depth 4 nodes 9
--  OUTPUT: largest: x-(y-z)-(x-y)
--  OUTPUT: roundtrip TRUE
--  OUTPUT: edited: x-y-(x-y)

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: 1+2*3 = 7  depth 3 nodes 5
--  OUTPUT: (1+2)*3 = 9  depth 3 nodes 5
--  OUTPUT: x*x-4*y = 33  depth 3 nodes 7
--  OUTPUT: m(x,m(y,10))%7 = 3  depth 4 nodes 7
--  OUTPUT: x-(y-z)-(x-y) = 0  depth 4 nodes 9
--  OUTPUT: -(x+1)*-y =-12  depth 4 nodes 7
--  OUTPUT: x?y+1:z?2:3 =-1  depth 3 nodes 9
--  OUTPUT: x = 5  depth 1 nodes 1
--  OUTPUT: syntax error in "1 + * 2   ...": pos 5
--  OUTPUT: syntax error in "m(1 2)    ...": pos 5
--  OUTPUT: syntax error in "(x + y    ...": pos 41
--  OUTPUT: 100/(x-3)+8%3 = 52  depth 4 nodes 9
--  OUTPUT: largest: x-(y-z)-(x-y)
--  OUTPUT: roundtrip TRUE
--  OUTPUT: edited: x-y-(x-y)
