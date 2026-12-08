--  Corpus 2 (tools/review7/c/src/d28_regex.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  A small regular-expression engine: patterns (literals, '.', '*', '+',
--  '?', '|', parentheses) are parsed by recursive descent into an AST of
--  optional nodes, simplified (X := X.Left style rewrites), and matched by
--  a backtracking matcher using continuations represented as optional
--  "rest" lists (with a guard against empty star repetitions).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D28_Regex is

   type Kind is (Lit, Any, Seq, Alt, Star, Plus, Opt, Empty);

   type Re is record
      K           : Kind;
      C           : Character := ' ';
      Left, Right : null or Re;
   end record;
   subtype Pat is null or Re;

   type Cont is record          --  continuation: list of patterns to match
      P     : Pat;
      Next  : null or Cont;
      Guard : Natural := 0;     --  for a star repetition: must pass Guard
   end record;
   subtype Rest is null or Cont;

   Src : String (1 .. 40);
   Len, Pos : Natural;

   function Parse_Alt return Pat;

   function Parse_Atom return Pat is
      R : Pat;
   begin
      if Src (Pos) = '(' then
         Pos := Pos + 1;
         R := Parse_Alt;
         Pos := Pos + 1;                 --  skip ')'
      elsif Src (Pos) = '.' then
         R := Re'(K => Any, others => <>);
         Pos := Pos + 1;
      else
         R := Re'(K => Lit, C => Src (Pos), others => <>);
         Pos := Pos + 1;
      end if;
      while Pos <= Len and then Src (Pos) in '*' | '+' | '?' loop
         R := Re'(K => (case Src (Pos) is when '*' => Star, when '+' => Plus,
                                         when others => Opt),
                  Left => R, others => <>);
         Pos := Pos + 1;
      end loop;
      return R;
   end Parse_Atom;

   function Parse_Seq return Pat is
      R : Pat := Re'(K => Empty, others => <>);
   begin
      while Pos <= Len and then Src (Pos) not in '|' | ')' loop
         R := Re'(K => Seq, Left => R, Right => Parse_Atom, others => <>);
      end loop;
      return R;
   end Parse_Seq;

   function Parse_Alt return Pat is
      R : Pat := Parse_Seq;
   begin
      while Pos <= Len and then Src (Pos) = '|' loop
         Pos := Pos + 1;
         R := Re'(K => Alt, Left => R, Right => Parse_Seq, others => <>);
      end loop;
      return R;
   end Parse_Alt;

   function Parse (S : String) return Pat is
   begin
      Len := S'Length;
      Src (1 .. Len) := S;
      Pos := 1;
      return Parse_Alt;
   end Parse;

   --  remove Seq(Empty, X) => X and Star(Star X) => Star X, in place
   procedure Simplify (P : in out Pat) is
   begin
      if P = null then
         return;
      end if;
      Simplify (P.Left);
      Simplify (P.Right);
      if P.K = Seq and then P.Left.K = Empty then
         P := P.Right;
      elsif P.K = Seq and then P.Right.K = Empty then
         P := P.Left;
      elsif P.K = Star and then P.Left.K in Star | Plus then
         P.Left := P.Left.Left;
      elsif P.K = Plus then
         --  X+ => X X*
         --  "others => <>" in the inner aggregate gives a false positive
         --  Program_Error (repro/a_agg_box.adb); spell the defaults out
         P := Re'(K => Seq, Left => P.Left,
                  Right => Re'(K => Star, Left => P.Left, C => ' ', Right => null),
                  others => <>);
      end if;
   end Simplify;

   function Image (P : Pat) return String is
     (if P = null then "?"
      else (case P.K is
               when Lit   => (1 => P.C),
               when Any   => ".",
               when Empty => "",
               when Seq   => Image (P.Left) & Image (P.Right),
               when Alt   => "(" & Image (P.Left) & "|" & Image (P.Right) & ")",
               when Star  => "{" & Image (P.Left) & "}*",
               when Plus  => "{" & Image (P.Left) & "}+",
               when Opt   => "{" & Image (P.Left) & "}?"));

   Steps : Natural := 0;

   function Match (P : Pat; K : Rest; S : String; I : Positive) return Boolean;

   function Match_Rest (K : Rest; S : String; I : Positive) return Boolean is
     (if K = null then I = S'Last + 1
      elsif I <= K.Guard then False          --  empty repetition
      else Match (K.P, K.Next, S, I));

   function Match (P : Pat; K : Rest; S : String; I : Positive) return Boolean
   is
   begin
      Steps := Steps + 1;
      case P.K is
         when Empty =>
            return Match_Rest (K, S, I);
         when Lit | Any =>
            return I <= S'Last
              and then (P.K = Any or else S (I) = P.C)
              and then Match_Rest (K, S, I + 1);
         when Seq =>
            return Match (P.Left, Cont'(P.Right, K, 0), S, I);
         when Alt =>
            return Match (P.Left, K, S, I) or else Match (P.Right, K, S, I);
         when Opt =>
            return Match (P.Left, K, S, I) or else Match_Rest (K, S, I);
         when Star =>
            --  try one more repetition (must consume), then stop
            return (I <= S'Last
                    and then Match (P.Left, Cont'(P, K, Guard => I), S, I)
                    and then True)
              or else Match_Rest (K, S, I);
         when Plus =>
            return Match (P.Left, Cont'(Re'(K => Star, Left => P.Left,
                                            others => <>), K, 0), S, I);
      end case;
   end Match;

   function Full_Match (P : Pat; S : String) return Boolean is
     (Match (P, null, S & "", 1));

   type Case_T is record
      P : String (1 .. 12);
      S : String (1 .. 10);
   end record;
   function Trim (S : String) return String is
     (if S'Length = 0 or else S (S'Last) /= ' ' then S
      else Trim (S (S'First .. S'Last - 1)));

   Cases : constant array (1 .. 9) of Case_T :=
     [("a*b         ", "aaab      "), ("a*b         ", "aaa       "),
      ("(ab|cd)+    ", "abcdab    "), ("(ab|cd)+    ", "abc       "),
      ("x.?y        ", "xzy       "), ("x.?y        ", "xy        "),
      ("(a*)*b      ", "aaaaab    "), ("h(e|a)l+o   ", "hallllo   "),
      ("((a|b)c)*d? ", "acbcac    ")];
begin
   for T of Cases loop
      declare
         Raw : Pat := Parse (Trim (T.P));
         Simp : Pat := Raw;
         R1, R2 : Boolean;
         S1, S2 : Natural;
      begin
         Simplify (Simp);
         Steps := 0;
         R1 := Full_Match (Raw, Trim (T.S));
         S1 := Steps;
         Steps := 0;
         R2 := Full_Match (Simp, Trim (T.S));
         S2 := Steps;
         Put_Line (Trim (T.P) & " ~ " & Trim (T.S) & " : " & R1'Image
                   & " simplified " & Image (Simp) & " : " & R2'Image
                   & (if R1 = R2 then "" else "  MISMATCH")
                   & " steps" & S1'Image & S2'Image);
         Raw := null;
      end;
   end loop;
end Opt_Corpus2_D28_Regex;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: a*b ~ aaab : TRUE simplified {a}*b : TRUE steps 12 10
--  OUTPUT: a*b ~ aaa : FALSE simplified {a}*b : FALSE steps 14 12
--  OUTPUT: (ab|cd)+ ~ abcdab : TRUE simplified (ab|cd){(ab|cd)}* : TRUE steps 28 18
--  OUTPUT: (ab|cd)+ ~ abc : FALSE simplified (ab|cd){(ab|cd)}* : FALSE steps 24 14
--  OUTPUT: x.?y ~ xzy : TRUE simplified x{.}?y : TRUE steps 8 6
--  OUTPUT: x.?y ~ xy : TRUE simplified x{.}?y : TRUE steps 9 7
--  OUTPUT: (a*)*b ~ aaaaab : TRUE simplified {a}*b : TRUE steps 24 14
--  OUTPUT: h(e|a)l+o ~ hallllo : TRUE simplified h(e|a)l{l}*o : TRUE steps 24 18
--  OUTPUT: ((a|b)c)*d? ~ acbcac : TRUE simplified {(a|b)c}*{d}? : TRUE steps 36 20

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: a*b ~ aaab : TRUE simplified {a}*b : TRUE steps 12 10
--  OUTPUT: a*b ~ aaa : FALSE simplified {a}*b : FALSE steps 14 12
--  OUTPUT: (ab|cd)+ ~ abcdab : TRUE simplified (ab|cd){(ab|cd)}* : TRUE steps 28 18
--  OUTPUT: (ab|cd)+ ~ abc : FALSE simplified (ab|cd){(ab|cd)}* : FALSE steps 24 14
--  OUTPUT: x.?y ~ xzy : TRUE simplified x{.}?y : TRUE steps 8 6
--  OUTPUT: x.?y ~ xy : TRUE simplified x{.}?y : TRUE steps 9 7
--  OUTPUT: (a*)*b ~ aaaaab : TRUE simplified {a}*b : TRUE steps 24 14
--  OUTPUT: h(e|a)l+o ~ hallllo : TRUE simplified h(e|a)l{l}*o : TRUE steps 24 18
--  OUTPUT: ((a|b)c)*d? ~ acbcac : TRUE simplified {(a|b)c}*{d}? : TRUE steps 36 20

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: a*b ~ aaab : TRUE simplified {a}*b : TRUE steps 12 10
--  OUTPUT: a*b ~ aaa : FALSE simplified {a}*b : FALSE steps 14 12
--  OUTPUT: (ab|cd)+ ~ abcdab : TRUE simplified (ab|cd){(ab|cd)}* : TRUE steps 28 18
--  OUTPUT: (ab|cd)+ ~ abc : FALSE simplified (ab|cd){(ab|cd)}* : FALSE steps 24 14
--  OUTPUT: x.?y ~ xzy : TRUE simplified x{.}?y : TRUE steps 8 6
--  OUTPUT: x.?y ~ xy : TRUE simplified x{.}?y : TRUE steps 9 7
--  OUTPUT: (a*)*b ~ aaaaab : TRUE simplified {a}*b : TRUE steps 24 14
--  OUTPUT: h(e|a)l+o ~ hallllo : TRUE simplified h(e|a)l{l}*o : TRUE steps 24 18
--  OUTPUT: ((a|b)c)*d? ~ acbcac : TRUE simplified {(a|b)c}*{d}? : TRUE steps 36 20

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: a*b ~ aaab : TRUE simplified {a}*b : TRUE steps 12 10
--  OUTPUT: a*b ~ aaa : FALSE simplified {a}*b : FALSE steps 14 12
--  OUTPUT: (ab|cd)+ ~ abcdab : TRUE simplified (ab|cd){(ab|cd)}* : TRUE steps 28 18
--  OUTPUT: (ab|cd)+ ~ abc : FALSE simplified (ab|cd){(ab|cd)}* : FALSE steps 24 14
--  OUTPUT: x.?y ~ xzy : TRUE simplified x{.}?y : TRUE steps 8 6
--  OUTPUT: x.?y ~ xy : TRUE simplified x{.}?y : TRUE steps 9 7
--  OUTPUT: (a*)*b ~ aaaaab : TRUE simplified {a}*b : TRUE steps 24 14
--  OUTPUT: h(e|a)l+o ~ hallllo : TRUE simplified h(e|a)l{l}*o : TRUE steps 24 18
--  OUTPUT: ((a|b)c)*d? ~ acbcac : TRUE simplified {(a|b)c}*{d}? : TRUE steps 36 20
