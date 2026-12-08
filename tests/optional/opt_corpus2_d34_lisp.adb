--  Corpus 2 (tools/review7/c/src/d34_lisp.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  SWITCHES: -gnatwJ
--  Small Lisp: S-expressions as cons cells (Car/Cdr optionals inside a
--  variant record), a reader from a string, a printer, an evaluator with an
--  environment kept as an optional association list (define / let /
--  lambda with closures captured by copy / if / arithmetic / list ops),
--  recursive user functions (factorial, list length, map).

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus2_D34_Lisp is

   type Kind is (Nil, Int, Sym, Cons, Bool);
   subtype Sym_Name is String (1 .. 8);

   type Sexp (K : Kind := Nil) is record
      case K is
         when Nil  => null;
         when Int  => I : Integer;
         when Sym  => S : Sym_Name;
         when Bool => B : Boolean;
         when Cons => Car, Cdr : null or Sexp;
      end case;
   end record;

   subtype Obj is null or Sexp;

   type Binding is record
      Name  : Sym_Name;
      Val   : Sexp;
      Next  : null or Binding;
   end record;
   subtype Env is null or Binding;

   Eval_Error : exception;

   function Mk_Int (I : Integer) return Sexp is (Sexp'(Int, I));
   function Mk_Sym (S : String) return Sexp is
     (Sexp'(Sym, S & (S'Length + 1 .. 8 => ' ')));
   function Cons (A, B : Obj) return Sexp is (Sexp'(K => Cons, Car => A, Cdr => B));
   Empty : constant Sexp := (K => Nil);

   ---------------- reader ----------------
   Src : String (1 .. 1000);
   Src_Last, Pos : Natural;

   procedure Skip is
   begin
      while Pos <= Src_Last and then Src (Pos) = ' ' loop
         Pos := Pos + 1;
      end loop;
   end Skip;

   function Read return Sexp;

   function Read_List return Sexp is
   begin
      Skip;
      if Src (Pos) = ')' then
         Pos := Pos + 1;
         return Empty;
      end if;
      declare
         Head : constant Sexp := Read;
      begin
         return Cons (Head, Read_List);
      end;
   end Read_List;

   function Read return Sexp is
      Start : Positive;
   begin
      Skip;
      if Src (Pos) = '(' then
         Pos := Pos + 1;
         return Read_List;
      end if;
      Start := Pos;
      while Pos <= Src_Last and then Src (Pos) not in ' ' | '(' | ')' loop
         Pos := Pos + 1;
      end loop;
      declare
         Tok : constant String := Src (Start .. Pos - 1);
      begin
         if Tok (Tok'First) in '0' .. '9' then
            return Mk_Int (Integer'Value (Tok));
         elsif Tok = "#t" or else Tok = "#f" then
            return Sexp'(Bool, Tok = "#t");
         else
            return Mk_Sym (Tok);
         end if;
      end;
   end Read;

   function Parse (S : String) return Sexp is
   begin
      Src (1 .. S'Length) := S;
      Src_Last := S'Length;
      Pos := 1;
      return Read;
   end Parse;

   ---------------- printer ----------------
   function Image (X : Obj) return String;
   function Tail_Image (X : Obj) return String is
     (if X = null or else X.K = Nil then ")"
      elsif X.K = Cons then " " & Image (X.Car) & Tail_Image (X.Cdr)
      else " . " & Image (X) & ")");

   function Image (X : Obj) return String is
   begin
      if X = null then
         return "<none>";
      end if;
      case X.K is
         when Nil  => return "()";
         when Int  =>
            return (if X.I < 0 then X.I'Image else X.I'Image (2 .. X.I'Image'Last));
         when Sym  =>
            for J in reverse X.S'Range loop
               if X.S (J) /= ' ' then
                  return X.S (1 .. J);
               end if;
            end loop;
            return "";
         when Bool => return (if X.B then "#t" else "#f");
         when Cons => return "(" & Image (X.Car) & Tail_Image (X.Cdr);
      end case;
   end Image;

   ---------------- evaluator ----------------
   function Lookup (E : Env; Name : Sym_Name) return Sexp is
   begin
      if E = null then
         raise Eval_Error with "unbound";
      elsif E.Name = Name then
         return E.Val;
      else
         return Lookup (E.Next, Name);
      end if;
   end Lookup;

   function Is_Sym (X : Obj; Name : String) return Boolean is
     (X /= null and then X.K = Sym and then X.S = Mk_Sym (Name).S);

   function Nth (X : Obj; N : Positive) return Sexp is
     (if N = 1 then X.Car else Nth (X.Cdr, N - 1));

   Global : Env;

   function Eval (X : Sexp; E : Env) return Sexp;

   function Eval_List (L : Obj; E : Env) return Sexp is
     (if L = null or else L.K = Nil then Empty
      else Cons (Eval (L.Car, E), Eval_List (L.Cdr, E)));

   function Bind (Params, Args : Obj; E : Env) return Env is
     (if Params = null or else Params.K = Nil then E
      else Binding'(Params.Car.S, Args.Car, Bind (Params.Cdr, Args.Cdr, E)));

   function Apply (F : Sexp; Args : Sexp) return Sexp is
   begin
      if F.K = Sym then
         declare
            A : constant Integer := (if Args.K = Cons and then Args.Car.K = Int
                                     then Args.Car.I else 0);
            B : constant Integer :=
              (if Args.K = Cons and then Args.Cdr.K = Cons
                  and then Args.Cdr.Car.K = Int then Args.Cdr.Car.I else 0);
         begin
            if Is_Sym (F, "+") then return Mk_Int (A + B);
            elsif Is_Sym (F, "-") then return Mk_Int (A - B);
            elsif Is_Sym (F, "*") then return Mk_Int (A * B);
            elsif Is_Sym (F, "<") then return Sexp'(Bool, A < B);
            elsif Is_Sym (F, "=") then return Sexp'(Bool, A = B);
            elsif Is_Sym (F, "car") then return Args.Car.Car;
            elsif Is_Sym (F, "cdr") then return Args.Car.Cdr;
            elsif Is_Sym (F, "cons") then return Cons (Args.Car, Args.Cdr.Car);
            elsif Is_Sym (F, "null?") then return Sexp'(Bool, Args.Car.K = Nil);
            end if;
         end;
         raise Eval_Error with "unknown primitive";
      end if;
      --  closure: (lambda params body . captured-env-marker)
      return Eval (Nth (F, 3), Bind (Nth (F, 2), Args, Global));
   end Apply;

   function Eval (X : Sexp; E : Env) return Sexp is
   begin
      case X.K is
         when Nil | Int | Bool => return X;
         when Sym =>
            if Is_Sym (X, "+") or else Is_Sym (X, "-") or else Is_Sym (X, "*")
              or else Is_Sym (X, "<") or else Is_Sym (X, "=") or else Is_Sym (X, "car")
              or else Is_Sym (X, "cdr") or else Is_Sym (X, "cons") or else Is_Sym (X, "null?")
            then
               return X;
            end if;
            return Lookup (E, X.S);
         when Cons =>
            if Is_Sym (X.Car, "quote") then
               return X.Cdr.Car;
            elsif Is_Sym (X.Car, "if") then
               declare
                  C : constant Sexp := Eval (Nth (X, 2), E);
               begin
                  return Eval (Nth (X, (if C.K = Bool and then not C.B then 4 else 3)), E);
               end;
            elsif Is_Sym (X.Car, "lambda") then
               return X;
            elsif Is_Sym (X.Car, "let") then
               declare
                  B : constant Sexp := Nth (X, 2);
               begin
                  return Eval (Nth (X, 3),
                               Binding'(B.Car.S, Eval (B.Cdr.Car, E), E));
               end;
            elsif Is_Sym (X.Car, "define") then
               Global := Binding'(X.Cdr.Car.S, Eval (Nth (X, 3), E), Global);
               return X.Cdr.Car;
            else
               return Apply (Eval (X.Car, E), Eval_List (X.Cdr, E));
            end if;
      end case;
   end Eval;

   procedure Run (S : String) is
   begin
      declare
         R : constant Sexp := Eval (Parse (S), Global);
      begin
         Put_Line (S & " => " & Image (R));
      end;
   exception
      when Eval_Error =>
         Put_Line (S & " => error");
   end Run;

   function Env_Size (E : Env) return Natural is
     (if E = null then 0 else 1 + Env_Size (E.Next));
begin
   Run ("(+ 1 2)");
   Run ("(quote (a b (c d) 4))");
   Run ("(cons 1 (quote (2 3)))");
   Run ("(car (cdr (quote (1 2 3))))");
   Run ("(define sq (lambda (x) (* x x)))");
   Run ("(sq 12)");
   Run ("(define fact (lambda (n) (if (< n 2) 1 (* n (fact (- n 1))))))");
   Run ("(fact 10)");
   Run ("(define len (lambda (l) (if (null? l) 0 (+ 1 (len (cdr l))))))");
   Run ("(len (quote (a b c d e f g)))");
   Run ("(define map (lambda (f l) (if (null? l) (quote ()) (cons (f (car l)) (map f (cdr l))))))");
   Run ("(map sq (quote (1 2 3 4 5)))");
   Run ("(let (y 5) (+ y (sq y)))");
   Run ("(undef 1)");
   Run ("(define fib (lambda (n) (if (< n 2) n (+ (fib (- n 1)) (fib (- n 2))))))");
   Run ("(fib 15)");
   Put_Line ("globals" & Env_Size (Global)'Image);
   --  shadow and drop the most recent definitions
   Global := Global.Next.Next;
   Run ("(fact 5)");
   Run ("(map (lambda (x) (+ x 1)) (quote (10 20)))");
   Global := null;
   Run ("(sq 2)");
end Opt_Corpus2_D34_Lisp;

--  No VALGRIND: valgrind reports "Conditional jump or move depends on uninitialised
--  value(s)" in the size function of a discriminated record at -O0,
--  with -gnatp as well (tools/review7/c/repro/b_uninit_discr.adb);
--  unrelated to the interference check.

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: (+ 1 2) => 3
--  OUTPUT: (quote (a b (c d) 4)) => (a b (c d) 4)
--  OUTPUT: (cons 1 (quote (2 3))) => (1 2 3)
--  OUTPUT: (car (cdr (quote (1 2 3)))) => 2
--  OUTPUT: (define sq (lambda (x) (* x x))) => sq
--  OUTPUT: (sq 12) => 144
--  OUTPUT: (define fact (lambda (n) (if (< n 2) 1 (* n (fact (- n 1)))))) => fact
--  OUTPUT: (fact 10) => 3628800
--  OUTPUT: (define len (lambda (l) (if (null? l) 0 (+ 1 (len (cdr l)))))) => len
--  OUTPUT: (len (quote (a b c d e f g))) => 7
--  OUTPUT: (define map (lambda (f l) (if (null? l) (quote ()) (cons (f (car l)) (map f (cdr l)))))) => map
--  OUTPUT: (map sq (quote (1 2 3 4 5))) => (1 4 9 16 25)
--  OUTPUT: (let (y 5) (+ y (sq y))) => 30
--  OUTPUT: (undef 1) => error
--  OUTPUT: (define fib (lambda (n) (if (< n 2) n (+ (fib (- n 1)) (fib (- n 2)))))) => fib
--  OUTPUT: (fib 15) => 610
--  OUTPUT: globals 5
--  OUTPUT: (fact 5) => 120
--  OUTPUT: (map (lambda (x) (+ x 1)) (quote (10 20))) => error
--  OUTPUT: (sq 2) => error

--  TEST: run -gnatX0 -O2 -gnatwJ
--  OUTPUT: (+ 1 2) => 3
--  OUTPUT: (quote (a b (c d) 4)) => (a b (c d) 4)
--  OUTPUT: (cons 1 (quote (2 3))) => (1 2 3)
--  OUTPUT: (car (cdr (quote (1 2 3)))) => 2
--  OUTPUT: (define sq (lambda (x) (* x x))) => sq
--  OUTPUT: (sq 12) => 144
--  OUTPUT: (define fact (lambda (n) (if (< n 2) 1 (* n (fact (- n 1)))))) => fact
--  OUTPUT: (fact 10) => 3628800
--  OUTPUT: (define len (lambda (l) (if (null? l) 0 (+ 1 (len (cdr l)))))) => len
--  OUTPUT: (len (quote (a b c d e f g))) => 7
--  OUTPUT: (define map (lambda (f l) (if (null? l) (quote ()) (cons (f (car l)) (map f (cdr l)))))) => map
--  OUTPUT: (map sq (quote (1 2 3 4 5))) => (1 4 9 16 25)
--  OUTPUT: (let (y 5) (+ y (sq y))) => 30
--  OUTPUT: (undef 1) => error
--  OUTPUT: (define fib (lambda (n) (if (< n 2) n (+ (fib (- n 1)) (fib (- n 2)))))) => fib
--  OUTPUT: (fib 15) => 610
--  OUTPUT: globals 5
--  OUTPUT: (fact 5) => 120
--  OUTPUT: (map (lambda (x) (+ x 1)) (quote (10 20))) => error
--  OUTPUT: (sq 2) => error

--  TEST: run -gnatX0 -gnatp -gnatwJ
--  OUTPUT: (+ 1 2) => 3
--  OUTPUT: (quote (a b (c d) 4)) => (a b (c d) 4)
--  OUTPUT: (cons 1 (quote (2 3))) => (1 2 3)
--  OUTPUT: (car (cdr (quote (1 2 3)))) => 2
--  OUTPUT: (define sq (lambda (x) (* x x))) => sq
--  OUTPUT: (sq 12) => 144
--  OUTPUT: (define fact (lambda (n) (if (< n 2) 1 (* n (fact (- n 1)))))) => fact
--  OUTPUT: (fact 10) => 3628800
--  OUTPUT: (define len (lambda (l) (if (null? l) 0 (+ 1 (len (cdr l)))))) => len
--  OUTPUT: (len (quote (a b c d e f g))) => 7
--  OUTPUT: (define map (lambda (f l) (if (null? l) (quote ()) (cons (f (car l)) (map f (cdr l)))))) => map
--  OUTPUT: (map sq (quote (1 2 3 4 5))) => (1 4 9 16 25)
--  OUTPUT: (let (y 5) (+ y (sq y))) => 30
--  OUTPUT: (undef 1) => error
--  OUTPUT: (define fib (lambda (n) (if (< n 2) n (+ (fib (- n 1)) (fib (- n 2)))))) => fib
--  OUTPUT: (fib 15) => 610
--  OUTPUT: globals 5
--  OUTPUT: (fact 5) => 120
--  OUTPUT: (map (lambda (x) (+ x 1)) (quote (10 20))) => error
--  OUTPUT: (sq 2) => error

--  TEST: run -gnatX0 -gnatp -O2 -gnatwJ
--  OUTPUT: (+ 1 2) => 3
--  OUTPUT: (quote (a b (c d) 4)) => (a b (c d) 4)
--  OUTPUT: (cons 1 (quote (2 3))) => (1 2 3)
--  OUTPUT: (car (cdr (quote (1 2 3)))) => 2
--  OUTPUT: (define sq (lambda (x) (* x x))) => sq
--  OUTPUT: (sq 12) => 144
--  OUTPUT: (define fact (lambda (n) (if (< n 2) 1 (* n (fact (- n 1)))))) => fact
--  OUTPUT: (fact 10) => 3628800
--  OUTPUT: (define len (lambda (l) (if (null? l) 0 (+ 1 (len (cdr l)))))) => len
--  OUTPUT: (len (quote (a b c d e f g))) => 7
--  OUTPUT: (define map (lambda (f l) (if (null? l) (quote ()) (cons (f (car l)) (map f (cdr l)))))) => map
--  OUTPUT: (map sq (quote (1 2 3 4 5))) => (1 4 9 16 25)
--  OUTPUT: (let (y 5) (+ y (sq y))) => 30
--  OUTPUT: (undef 1) => error
--  OUTPUT: (define fib (lambda (n) (if (< n 2) n (+ (fib (- n 1)) (fib (- n 2)))))) => fib
--  OUTPUT: (fib 15) => 610
--  OUTPUT: globals 5
--  OUTPUT: (fact 5) => 120
--  OUTPUT: (map (lambda (x) (+ x 1)) (quote (10 20))) => error
--  OUTPUT: (sq 2) => error
