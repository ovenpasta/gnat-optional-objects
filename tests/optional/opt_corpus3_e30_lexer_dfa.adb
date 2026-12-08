--  Review 8 corpus program (tools/review8/c/src/e30_lexer_dfa.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Table-driven lexer. The automaton is an array of optional state
--  records, each owning an optional list of character-range transitions.
--  Tokens are collected into an optional singly linked list (appended
--  recursively at the end), keywords are recognised through an optional
--  binary search tree, whitespace and comments are filtered out of the
--  token list in place, and token statistics are gathered.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E30_Lexer_Dfa is

   type Token_Kind is
     (T_None, T_Ident, T_Keyword, T_Int, T_Real, T_Op, T_Space, T_Comment,
      T_String, T_Error);

   Max_States : constant := 12;
   subtype State_Id is Natural range 0 .. Max_States;   --  0 = dead

   type Transition is record
      Lo, Hi : Character;
      Target : State_Id;
      Next   : null or Transition;
   end record;
   subtype Trans_List is null or Transition;

   type State is record
      Accepts : Token_Kind := T_None;
      Moves   : Trans_List;
   end record;

   type Automaton is array (1 .. Max_States) of null or State;

   subtype Lexeme is String (1 .. 12);

   type Token is record
      Kind : Token_Kind;
      Text : Lexeme;
      Len  : Natural;
      Line : Positive;
      Next : null or Token;
   end record;
   subtype Token_List is null or Token;

   type Keyword is record
      Word        : Lexeme;
      Uses        : Natural := 0;
      Left, Right : null or Keyword;
   end record;
   subtype Keyword_Tree is null or Keyword;

   function Pad (S : String) return Lexeme is
      R : Lexeme := (others => ' ');
   begin
      R (1 .. Natural'Min (S'Length, 12)) :=
        S (S'First .. S'First + Natural'Min (S'Length, 12) - 1);
      return R;
   end Pad;

   Dfa : Automaton;

   procedure Add_Move (Moves : in out Trans_List; Lo, Hi : Character;
                       Target : State_Id) is
   begin
      if Moves = null then
         Moves := Transition'(Lo, Hi, Target, null);
      else
         Add_Move (Moves.Next, Lo, Hi, Target);
      end if;
   end Add_Move;

   procedure Arc (From : Positive; Lo, Hi : Character; To : State_Id) is
   begin
      if Dfa (From) = null then
         Dfa (From) := State'(Accepts => T_None, Moves => null);
      end if;
      Add_Move (Dfa (From).Moves, Lo, Hi, To);
   end Arc;

   procedure Accepting (S : Positive; K : Token_Kind) is
   begin
      if Dfa (S) = null then
         Dfa (S) := State'(Accepts => K, Moves => null);
      else
         Dfa (S).Accepts := K;
      end if;
   end Accepting;

   function Step (S : State_Id; C : Character) return State_Id is
      M : Trans_List;
   begin
      if S = 0 or else Dfa (S) = null then
         return 0;
      end if;
      M := Dfa (S).Moves;
      while M /= null loop
         if C in M.Lo .. M.Hi then
            return M.Target;
         end if;
         M := M.Next;
      end loop;
      return 0;
   end Step;

   procedure Build_Dfa is
   begin
      --  1 start; 2 ident; 3 int; 4 int "." ; 5 real; 6 op; 7 space;
      --  8 "-" ; 9 "--" comment; 10 string open; 11 string closed;
      --  12 ":" or "<" etc. followed by "="
      Arc (1, 'a', 'z', 2);
      Arc (1, 'A', 'Z', 2);
      Arc (2, 'a', 'z', 2);
      Arc (2, 'A', 'Z', 2);
      Arc (2, '0', '9', 2);
      Arc (2, '_', '_', 2);
      Accepting (2, T_Ident);
      Arc (1, '0', '9', 3);
      Arc (3, '0', '9', 3);
      Arc (3, '.', '.', 4);
      Accepting (3, T_Int);
      Arc (4, '0', '9', 5);
      Arc (5, '0', '9', 5);
      Accepting (5, T_Real);
      Arc (1, '+', '+', 6);
      Arc (1, '*', '*', 6);
      Arc (1, '/', '/', 6);
      Arc (1, '(', ')', 6);
      Arc (1, ';', ';', 6);
      Arc (1, '=', '=', 6);
      Accepting (6, T_Op);
      Arc (1, ' ', ' ', 7);
      Arc (7, ' ', ' ', 7);
      Accepting (7, T_Space);
      Arc (1, '-', '-', 8);
      Accepting (8, T_Op);
      Arc (8, '-', '-', 9);
      Arc (9, ' ', '~', 9);
      Accepting (9, T_Comment);
      Arc (1, '"', '"', 10);
      Arc (10, ' ', '!', 10);
      Arc (10, '#', '~', 10);
      Arc (10, '"', '"', 11);
      Accepting (11, T_String);
      Arc (1, ':', ':', 12);
      Arc (1, '<', '<', 12);
      Arc (1, '>', '>', 12);
      Accepting (12, T_Op);
      Arc (12, '=', '=', 6);
   end Build_Dfa;

   procedure Add_Keyword (T : in out Keyword_Tree; W : Lexeme) is
   begin
      if T = null then
         T := Keyword'(Word => W, Uses => 0, Left => null, Right => null);
      elsif W < T.Word then
         Add_Keyword (T.Left, W);
      elsif W > T.Word then
         Add_Keyword (T.Right, W);
      end if;
   end Add_Keyword;

   procedure Check_Keyword (T : in out Keyword_Tree; W : Lexeme;
                            Is_Kw : out Boolean) is
   begin
      if T = null then
         Is_Kw := False;
      elsif W < T.Word then
         Check_Keyword (T.Left, W, Is_Kw);
      elsif W > T.Word then
         Check_Keyword (T.Right, W, Is_Kw);
      else
         T.Uses := T.Uses + 1;
         Is_Kw := True;
      end if;
   end Check_Keyword;

   function Index_Space (W : Lexeme) return Natural is
   begin
      for I in W'Range loop
         if W (I) = ' ' then
            return I - 1;
         end if;
      end loop;
      return W'Last;
   end Index_Space;

   procedure Print_Keywords (T : Keyword_Tree) is
   begin
      if T /= null then
         Print_Keywords (T.Left);
         if T.Uses > 0 then
            Put (" " & T.Word (1 .. Index_Space (T.Word)) & T.Uses'Image);
         end if;
         Print_Keywords (T.Right);
      end if;
   end Print_Keywords;

   Keywords : Keyword_Tree;

   procedure Append (L : in out Token_List; T : Token) is
   begin
      if L = null then
         L := T;
      else
         Append (L.Next, T);
      end if;
   end Append;

   procedure Lex (Src : String; Line : Positive; Into : in out Token_List) is
      I : Positive := Src'First;
   begin
      while I <= Src'Last loop
         declare
            S          : State_Id := 1;
            Last_Acc   : Natural := 0;
            Last_Kind  : Token_Kind := T_None;
            J          : Natural := I;
         begin
            while J <= Src'Last loop
               S := Step (S, Src (J));
               exit when S = 0;
               if Dfa (S).Accepts /= T_None then
                  Last_Acc := J;
                  Last_Kind := Dfa (S).Accepts;
               end if;
               J := J + 1;
            end loop;
            if Last_Acc = 0 then
               Append (Into, Token'(T_Error, Pad (Src (I .. I)), 1, Line,
                                    null));
               I := I + 1;
            else
               declare
                  Text : constant String := Src (I .. Last_Acc);
                  Kind : Token_Kind := Last_Kind;
                  Kw   : Boolean;
               begin
                  if Kind = T_Ident then
                     Check_Keyword (Keywords, Pad (Text), Kw);
                     if Kw then
                        Kind := T_Keyword;
                     end if;
                  end if;
                  Append (Into, Token'(Kind, Pad (Text), Text'Length, Line,
                                       null));
               end;
               I := Last_Acc + 1;
            end if;
         end;
      end loop;
   end Lex;

   procedure Drop_Trivia (L : in out Token_List; Dropped : in out Natural) is
   begin
      while L /= null and then L.Kind in T_Space | T_Comment loop
         L := L.Next;
         Dropped := Dropped + 1;
      end loop;
      if L /= null then
         Drop_Trivia (L.Next, Dropped);
      end if;
   end Drop_Trivia;

   function Count (L : Token_List; K : Token_Kind) return Natural is
     (if L = null then 0
      else Boolean'Pos (L.Kind = K) + Count (L.Next, K));

   procedure Print (L : Token_List) is
      Cur : Token_List := L;
      Line : Natural := 0;
   begin
      while Cur /= null loop
         if Cur.Line /= Line then
            if Line /= 0 then
               New_Line;
            end if;
            Line := Cur.Line;
            Put (Line'Image & ":");
         end if;
         Put (" " & Cur.Kind'Image (3 .. Cur.Kind'Image'Last) & "("
              & Cur.Text (1 .. Natural'Min (Cur.Len, 12)) & ")");
         Cur := Cur.Next;
      end loop;
      New_Line;
   end Print;

   function Reverse_List (L : Token_List) return Token_List is
      Result : Token_List;
      Cur    : Token_List := L;
   begin
      while Cur /= null loop
         Result := Token'(Cur.Kind, Cur.Text, Cur.Len, Cur.Line, Result);
         Cur := Cur.Next;
      end loop;
      return Result;
   end Reverse_List;

   type Source is array (Positive range <>) of String (1 .. 40);

   function L (S : String) return String is
      R : String (1 .. 40) := (others => ' ');
   begin
      R (1 .. S'Length) := S;
      return R;
   end L;

   Program : constant Source :=
     (L ("procedure Main is  -- entry point"),
      L ("   X : Integer := 42;"),
      L ("   Y : Float := 3.14 * 2.0;"),
      L ("begin"),
      L ("   if X >= 10 then Put (""big""); end if;"),
      L ("   X := X - 1; Y := Y / 7. ; Z := $ ;"),
      L ("end Main;"));

   Tokens  : Token_List;
   Dropped : Natural := 0;
begin
   Build_Dfa;
   for W of Source'(L ("procedure"), L ("is"), L ("begin"), L ("end"),
                    L ("if"), L ("then"), L ("else"), L ("loop"))
   loop
      Add_Keyword (Keywords, Pad (W (1 .. 12)));
   end loop;
   for L in Program'Range loop
      Lex (Program (L), L, Tokens);
   end loop;
   Put_Line ("raw tokens:");
   Print (Tokens);
   for K in Token_Kind range T_Ident .. T_Error loop
      Put (" " & K'Image & Count (Tokens, K)'Image);
   end loop;
   New_Line;
   Drop_Trivia (Tokens, Dropped);
   Put_Line ("dropped" & Dropped'Image & " trivia tokens:");
   Print (Tokens);
   Put ("keywords used:");
   Print_Keywords (Keywords);
   New_Line;
   declare
      Rev : constant Token_List := Reverse_List (Tokens);
   begin
      Put_Line ("first of reversed: " & Rev.Text (1 .. Rev.Len)
                & ", last of reversed: "
                & Reverse_List (Rev).Text (1 .. Reverse_List (Rev).Len));
      Put_Line ("double reverse equal: "
                & Boolean'Image (Reverse_List (Rev) = Tokens));
   end;
   Tokens := null;
   Put_Line ("tokens left:" & Count (Tokens, T_Ident)'Image);
end Opt_Corpus3_E30_Lexer_Dfa;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: raw tokens:
--  OUTPUT:  1: KEYWORD(procedure) SPACE( ) IDENT(Main) SPACE( ) KEYWORD(is) SPACE(  ) COMMENT(-- entry poi)
--  OUTPUT:  2: SPACE(   ) IDENT(X) SPACE( ) OP(:) SPACE( ) IDENT(Integer) SPACE( ) OP(:=) SPACE( ) INT(42) OP(;) SPACE(            )
--  OUTPUT:  3: SPACE(   ) IDENT(Y) SPACE( ) OP(:) SPACE( ) IDENT(Float) SPACE( ) OP(:=) SPACE( ) REAL(3.14) SPACE( ) OP(*) SPACE( ) REAL(2.0) OP(;) SPACE(            )
--  OUTPUT:  4: KEYWORD(begin) SPACE(            )
--  OUTPUT:  5: SPACE(   ) KEYWORD(if) SPACE( ) IDENT(X) SPACE( ) OP(>=) SPACE( ) INT(10) SPACE( ) KEYWORD(then) SPACE( ) IDENT(Put) SPACE( ) OP(() STRING("big") OP()) OP(;) SPACE( ) KEYWORD(end) SPACE( ) KEYWORD(if) OP(;) SPACE( )
--  OUTPUT:  6: SPACE(   ) IDENT(X) SPACE( ) OP(:=) SPACE( ) IDENT(X) SPACE( ) OP(-) SPACE( ) INT(1) OP(;) SPACE( ) IDENT(Y) SPACE( ) OP(:=) SPACE( ) IDENT(Y) SPACE( ) OP(/) SPACE( ) INT(7) ERROR(.) SPACE( ) OP(;) SPACE( ) IDENT(Z) SPACE( ) OP(:=) SPACE( ) ERROR($) SPACE( ) OP(;) SPACE(   )
--  OUTPUT:  7: KEYWORD(end) SPACE( ) IDENT(Main) OP(;) SPACE(            )
--  OUTPUT:  T_IDENT 13 T_KEYWORD 8 T_INT 4 T_REAL 2 T_OP 21 T_SPACE 46 T_COMMENT 1 T_STRING 1 T_ERROR 2
--  OUTPUT: dropped 47 trivia tokens:
--  OUTPUT:  1: KEYWORD(procedure) IDENT(Main) KEYWORD(is)
--  OUTPUT:  2: IDENT(X) OP(:) IDENT(Integer) OP(:=) INT(42) OP(;)
--  OUTPUT:  3: IDENT(Y) OP(:) IDENT(Float) OP(:=) REAL(3.14) OP(*) REAL(2.0) OP(;)
--  OUTPUT:  4: KEYWORD(begin)
--  OUTPUT:  5: KEYWORD(if) IDENT(X) OP(>=) INT(10) KEYWORD(then) IDENT(Put) OP(() STRING("big") OP()) OP(;) KEYWORD(end) KEYWORD(if) OP(;)
--  OUTPUT:  6: IDENT(X) OP(:=) IDENT(X) OP(-) INT(1) OP(;) IDENT(Y) OP(:=) IDENT(Y) OP(/) INT(7) ERROR(.) OP(;) IDENT(Z) OP(:=) ERROR($) OP(;)
--  OUTPUT:  7: KEYWORD(end) IDENT(Main) OP(;)
--  OUTPUT: keywords used: begin 1 end 2 if 2 is 1 procedure 1 then 1
--  OUTPUT: first of reversed: ;, last of reversed: procedure
--  OUTPUT: double reverse equal: TRUE
--  OUTPUT: tokens left: 0

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: raw tokens:
--  OUTPUT:  1: KEYWORD(procedure) SPACE( ) IDENT(Main) SPACE( ) KEYWORD(is) SPACE(  ) COMMENT(-- entry poi)
--  OUTPUT:  2: SPACE(   ) IDENT(X) SPACE( ) OP(:) SPACE( ) IDENT(Integer) SPACE( ) OP(:=) SPACE( ) INT(42) OP(;) SPACE(            )
--  OUTPUT:  3: SPACE(   ) IDENT(Y) SPACE( ) OP(:) SPACE( ) IDENT(Float) SPACE( ) OP(:=) SPACE( ) REAL(3.14) SPACE( ) OP(*) SPACE( ) REAL(2.0) OP(;) SPACE(            )
--  OUTPUT:  4: KEYWORD(begin) SPACE(            )
--  OUTPUT:  5: SPACE(   ) KEYWORD(if) SPACE( ) IDENT(X) SPACE( ) OP(>=) SPACE( ) INT(10) SPACE( ) KEYWORD(then) SPACE( ) IDENT(Put) SPACE( ) OP(() STRING("big") OP()) OP(;) SPACE( ) KEYWORD(end) SPACE( ) KEYWORD(if) OP(;) SPACE( )
--  OUTPUT:  6: SPACE(   ) IDENT(X) SPACE( ) OP(:=) SPACE( ) IDENT(X) SPACE( ) OP(-) SPACE( ) INT(1) OP(;) SPACE( ) IDENT(Y) SPACE( ) OP(:=) SPACE( ) IDENT(Y) SPACE( ) OP(/) SPACE( ) INT(7) ERROR(.) SPACE( ) OP(;) SPACE( ) IDENT(Z) SPACE( ) OP(:=) SPACE( ) ERROR($) SPACE( ) OP(;) SPACE(   )
--  OUTPUT:  7: KEYWORD(end) SPACE( ) IDENT(Main) OP(;) SPACE(            )
--  OUTPUT:  T_IDENT 13 T_KEYWORD 8 T_INT 4 T_REAL 2 T_OP 21 T_SPACE 46 T_COMMENT 1 T_STRING 1 T_ERROR 2
--  OUTPUT: dropped 47 trivia tokens:
--  OUTPUT:  1: KEYWORD(procedure) IDENT(Main) KEYWORD(is)
--  OUTPUT:  2: IDENT(X) OP(:) IDENT(Integer) OP(:=) INT(42) OP(;)
--  OUTPUT:  3: IDENT(Y) OP(:) IDENT(Float) OP(:=) REAL(3.14) OP(*) REAL(2.0) OP(;)
--  OUTPUT:  4: KEYWORD(begin)
--  OUTPUT:  5: KEYWORD(if) IDENT(X) OP(>=) INT(10) KEYWORD(then) IDENT(Put) OP(() STRING("big") OP()) OP(;) KEYWORD(end) KEYWORD(if) OP(;)
--  OUTPUT:  6: IDENT(X) OP(:=) IDENT(X) OP(-) INT(1) OP(;) IDENT(Y) OP(:=) IDENT(Y) OP(/) INT(7) ERROR(.) OP(;) IDENT(Z) OP(:=) ERROR($) OP(;)
--  OUTPUT:  7: KEYWORD(end) IDENT(Main) OP(;)
--  OUTPUT: keywords used: begin 1 end 2 if 2 is 1 procedure 1 then 1
--  OUTPUT: first of reversed: ;, last of reversed: procedure
--  OUTPUT: double reverse equal: TRUE
--  OUTPUT: tokens left: 0
