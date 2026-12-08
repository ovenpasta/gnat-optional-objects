--  Corpus 2 (tools/review7/c/src/d44_recheck.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  Re-check of the review6 false positives claimed fixed, in realistic
--  code: (1) aggregate sources reading the target, e.g. functional-style
--  updates L := (V => Len (L), Next => L.Next) and the usual qualified
--  form T := Node'(..., Left => Put (T.Left, K), ...); (2) X := X.Left
--  through a variant part (expression simplifier); (3) short-circuit /
--  if-expression / case-expression conditions read before a call that
--  releases (cursor-consuming tokenizer).
--  Each section runs in its own handler so that one failure does not hide
--  the others.

with Ada.Text_IO;    use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;

procedure Opt_Corpus2_D44_Recheck is

   --  (1) persistent map with functional updates ---------------------------

   type Node is record
      Key   : Integer;
      Val   : Integer;
      Left  : null or Node;
      Right : null or Node;
   end record;
   subtype Map is null or Node;

   function Put (T : Map; K, V : Integer) return Map is
     (if T = null then Node'(K, V, null, null)
      elsif K < T.Key then Node'(T.Key, T.Val, Put (T.Left, K, V), T.Right)
      elsif K > T.Key then Node'(T.Key, T.Val, T.Left, Put (T.Right, K, V))
      else Node'(T.Key, V, T.Left, T.Right));

   function Size (T : Map) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   function Get (T : Map; K : Integer) return Integer is
     (if T = null then -1
      elsif K < T.Key then Get (T.Left, K)
      elsif K > T.Key then Get (T.Right, K) else T.Val);

   type Cell is record
      V    : Integer;
      Next : null or Cell;
   end record;
   subtype List is null or Cell;

   function Len (L : List) return Natural is
     (if L = null then 0 else 1 + Len (L.Next));

   procedure Section_1 is
      M : Map;
      L : List;
   begin
      for I in 1 .. 20 loop
         M := Put (M, (I * 7) mod 23, I);
      end loop;
      Put_Line ("1a functional puts: size" & Size (M)'Image);
      --  in-place style through the same functions: the target is read
      --  in the aggregate (unqualified form)
      M := (Key => M.Key, Val => Size (M), Left => M.Left, Right => M.Right);
      Put_Line ("1b unqualified aggregate: root val" & M.Val'Image);
      L := (1, (2, (3, null)));
      L := (V => Len (L), Next => L.Next);
      Put_Line ("1c list head" & L.V'Image);
      begin
         M := Node'(M.Key, M.Val, Put (M.Left, 100, 1), M.Right);
         Put_Line ("1d qualified aggregate with call on target part: ok size"
                   & Size (M)'Image);
      exception
         when E : Program_Error =>
            Put_Line ("1d qualified aggregate: " & Exception_Message (E));
      end;
      begin
         L := Cell'(V => Len (L), Next => L.Next);
         Put_Line ("1e qualified list aggregate: ok head" & L.V'Image);
      exception
         when E : Program_Error =>
            Put_Line ("1e qualified list aggregate: " & Exception_Message (E));
      end;
      Put_Line ("1 get 100:" & Get (M, 100)'Image);
   end Section_1;

   --  (2) simplifier through a variant part -------------------------------

   type Kind is (Lit, Plus, Times);
   type Expr (K : Kind := Lit) is record
      case K is
         when Lit => Value : Integer;
         when Plus | Times => L, R : null or Expr;
      end case;
   end record;
   subtype Ex is null or Expr;

   function Image (E : Ex) return String is
     (case E.K is
        when Lit => E.Value'Image,
        when Plus => "(" & Image (E.L) & " +" & Image (E.R) & ")",
        when Times => "(" & Image (E.L) & " *" & Image (E.R) & ")");

   function Is_Lit (E : Ex; V : Integer) return Boolean is
     (E.K = Lit and then E.Value = V);

   procedure Simplify (E : in out Ex) is
   begin
      if E.K = Lit then
         return;
      end if;
      Simplify (E.L);
      Simplify (E.R);
      case E.K is
         when Plus =>
            if Is_Lit (E.L, 0) then
               E := E.R;
            elsif Is_Lit (E.R, 0) then
               E := E.L;
            end if;
         when Times =>
            if Is_Lit (E.L, 1) then
               E := E.R;
            elsif Is_Lit (E.R, 1) then
               E := E.L;
            elsif Is_Lit (E.L, 0) or else Is_Lit (E.R, 0) then
               E := Expr'(Lit, 0);
            end if;
         when Lit =>
            null;
      end case;
   end Simplify;

   procedure Section_2 is
      E : Ex := Expr'(Plus, Expr'(Times, Expr'(Lit, 1),
                                  Expr'(Plus, Expr'(Lit, 7), Expr'(Lit, 0))),
                      Expr'(Times, Expr'(Lit, 0), Expr'(Lit, 9)));
   begin
      Put_Line ("2 before:" & Image (E));
      Simplify (E);
      Put_Line ("2 after: " & Image (E));
      E := Expr'(Plus, E, Expr'(Lit, 5));
      E := E.L;
      Put_Line ("2 unwrap:" & Image (E));
   end Section_2;

   --  (3) tokenizer consuming a global list -------------------------------

   Tokens : List;
   Consumed : Natural := 0;

   function Advance return Boolean is
   begin
      Tokens := Tokens.Next;
      Consumed := Consumed + 1;
      return Tokens /= null;
   end Advance;

   function Take return Integer is
      V : constant Integer := Tokens.V;
   begin
      Tokens := Tokens.Next;
      Consumed := Consumed + 1;
      return V;
   end Take;

   procedure Section_3 is
      Sum : Integer := 0;
      N   : Integer;
   begin
      for I in reverse 1 .. 10 loop
         Tokens := Cell'(I, Tokens);
      end loop;
      --  skip leading odd tokens
      while Tokens.V mod 2 = 1 and then Advance loop
         null;
      end loop;
      if Tokens.V = 2 and then Advance then
         Sum := Sum + 100;
      end if;
      N := (if Tokens.V > 2 then Take else 0);
      Sum := Sum + N;
      N := (case Tokens.V is when 4 => Take * 10, when others => 0);
      Sum := Sum + N;
      while Tokens /= null loop
         Sum := Sum + (if Tokens.V mod 3 = 0 then Take * 2 else Take);
      end loop;
      Put_Line ("3 sum" & Sum'Image & " consumed" & Consumed'Image);
   end Section_3;

   procedure Run (Name : String; P : access procedure) is
   begin
      P.all;
   exception
      when E : others =>
         Put_Line (Name & ": " & Exception_Name (E) & " " & Exception_Message (E));
   end Run;
begin
   Run ("section 1", Section_1'Access);
   Run ("section 2", Section_2'Access);
   Run ("section 3", Section_3'Access);
end Opt_Corpus2_D44_Recheck;


--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: 1a functional puts: size 20
--  OUTPUT: 1b unqualified aggregate: root val 20
--  OUTPUT: 1c list head 3
--  OUTPUT: 1d qualified aggregate with call on target part: ok size 21
--  OUTPUT: 1e qualified list aggregate: ok head 3
--  OUTPUT: 1 get 100:-1
--  OUTPUT: 2 before:(( 1 *( 7 + 0)) +( 0 * 9))
--  OUTPUT: 2 after:  7
--  OUTPUT: 2 unwrap: 7
--  OUTPUT: 3 sum 203 consumed 10

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: 1a functional puts: size 20
--  OUTPUT: 1b unqualified aggregate: root val 20
--  OUTPUT: 1c list head 3
--  OUTPUT: 1d qualified aggregate with call on target part: ok size 21
--  OUTPUT: 1e qualified list aggregate: ok head 3
--  OUTPUT: 1 get 100:-1
--  OUTPUT: 2 before:(( 1 *( 7 + 0)) +( 0 * 9))
--  OUTPUT: 2 after:  7
--  OUTPUT: 2 unwrap: 7
--  OUTPUT: 3 sum 203 consumed 10

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: 1a functional puts: size 20
--  OUTPUT: 1b unqualified aggregate: root val 20
--  OUTPUT: 1c list head 3
--  OUTPUT: 1d qualified aggregate with call on target part: ok size 21
--  OUTPUT: 1e qualified list aggregate: ok head 3
--  OUTPUT: 1 get 100:-1
--  OUTPUT: 2 before:(( 1 *( 7 + 0)) +( 0 * 9))
--  OUTPUT: 2 after:  7
--  OUTPUT: 2 unwrap: 7
--  OUTPUT: 3 sum 203 consumed 10

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: 1a functional puts: size 20
--  OUTPUT: 1b unqualified aggregate: root val 20
--  OUTPUT: 1c list head 3
--  OUTPUT: 1d qualified aggregate with call on target part: ok size 21
--  OUTPUT: 1e qualified list aggregate: ok head 3
--  OUTPUT: 1 get 100:-1
--  OUTPUT: 2 before:(( 1 *( 7 + 0)) +( 0 * 9))
--  OUTPUT: 2 after:  7
--  OUTPUT: 2 unwrap: 7
--  OUTPUT: 3 sum 203 consumed 10
