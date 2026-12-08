--  Interference check (pins), review6 item 6: non-interfering code must
--  not get Program_Error.
--    a  (review6/s/c02.adb) assignments of an aggregate whose components
--       call a function with a by-reference actual into the target: the
--       source is built in a region of its own, closed before the store;
--    b  (corpus/repro/r01_variant_self.adb) self-assignment through a
--       component of a variant part: the discriminant check calls a
--       function built by the compiler, which runs no user code;
--    c  (corpus/repro/r04_cond_then_release.adb) a part read completely
--       before a call that the language sequences after it (left operand
--       of and then / or else, condition of an if expression, selector of
--       a case expression, conditions of statements): no pin.
--  Two calls in one expression (review6/corpus/repro/r05_two_calls.adb,
--  N := Pop (Y.Next.Next) + Pop (Y.Next)) no longer get Program_Error
--  (review7 FP1): each call returns an Integer, a copy, and the pins of its
--  actual are removed when it returns, so the second call may replace the
--  block that the first one received. Unchanged, and still Program_Error:
--  the release of the object of an in out actual by a callee that has
--  copied it by reference (Set_G (G.Next)).

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_False_Positives is

   --  a

   type Node is record
      V    : Integer;
      Next : null or Node;
   end record;
   type Arr is array (1 .. 4) of Integer;
   type Rec is record
      A : Arr := (others => 0);
      N : Integer := 0;
   end record;
   L : null or Node;
   R : null or Rec;
   function Id (N : null or Node) return null or Node is (N);
   function Tail (N : null or Node) return null or Node is (N.Next);
   function Inc (A : Arr) return Arr is (A (1) + 1, A (2), A (3), A (4));
   function Len (N : null or Node) return Natural is
     (if N = null then 0 else 1 + Len (N.Next));
   function Bump (R : Rec) return Rec is ((A => R.A, N => R.N + 1));

   procedure Try_A (Case_Id : Positive) is
   begin
      L := (1, (2, (3, (4, null))));
      R := (A => (1, 2, 3, 4), N => 0);
      case Case_Id is
         when 1 => L := Tail (L);
         when 2 => L := Id (L.Next);
         when 3 => L.Next := Id (L.Next.Next);
         when 4 => L.Next := Tail (L.Next);
         when 5 => R.A := Inc (R.A);
         when 6 => R := Bump (R);
         when 7 => L := (V => Len (L), Next => L.Next);
         when 8 => L := (V => L.V, Next => Tail (L.Next));
         when others => R := (A => Inc (R.A), N => R.N);
      end case;
      Put_Line ("a" & Case_Id'Image & ": ok, length" & Len (L)'Image
                & ", R.A (1) =" & R.A (1)'Image);
   exception
      when Program_Error => Put_Line ("a" & Case_Id'Image & ": Program_Error");
   end Try_A;

   --  b

   type Kind is (Num, Add);
   type Expr (K : Kind := Num) is record
      case K is
         when Num => Value : Integer;
         when Add => Left, Right : null or Expr;
      end case;
   end record;
   type Cell is record
      V    : Integer;
      Next : null or Cell;
   end record;
   type Shape (Is_Group : Boolean := False) is record
      case Is_Group is
         when False => Radius : Integer;
         when True  => Members : null or Cell;
      end case;
   end record;
   function Id (E : null or Expr) return null or Expr is (E);
   X : null or Expr;
   S : null or Shape;

   procedure Try_B (Case_Id : Positive) is
   begin
      X := Expr'(Add, Expr'(Add, Expr'(Num, 1), Expr'(Num, 2)), Expr'(Num, 3));
      S := Shape'(True, Cell'(1, Cell'(2, Cell'(3, null))));
      case Case_Id is
         when 1 => X := X.Left;
         when 2 => X.Left := X.Left.Left;
         when 3 => X := Expr'(Add, X.Right, X.Left);
         when 4 => S.Members := S.Members.Next;
         when 5 => S.Members.Next := S.Members.Next.Next;
         when others => X := Id (X.Left);
      end case;
      Put_Line ("b" & Case_Id'Image & ": ok, X.K = " & X.K'Image
                & ", S.Members.V =" & S.Members.V'Image);
   exception
      when Program_Error => Put_Line ("b" & Case_Id'Image & ": Program_Error");
   end Try_B;

   --  c

   Y : null or Node;
   N : Integer := 0;
   B : Boolean;

   function Advance return Boolean is
   begin
      Y := Y.Next;
      return Y /= null;
   end Advance;

   function Clear return Integer is
   begin
      Y := null;
      return 0;
   end Clear;

   procedure Try_C (Case_Id : Positive) is
   begin
      Y := Node'(1, Node'(2, Node'(3, null)));
      case Case_Id is
         when 1 => if Y.V > 0 and then Advance then N := 1; end if;
         when 2 => if Y.Next /= null and then Advance then N := 2; end if;
         when 3 => B := Y.V < 0 or else Advance;
         when 4 => N := (if Y.V = 1 then Clear else 0);
         when 5 => N := (case Y.V is when 1 => Clear, when others => 0);
         when 6 => if Y.Next.Next.V = 3 and then Advance then N := 6; end if;
         when 7 => while Y.V > 0 and then Advance loop N := 7; end loop;
         when 8 => loop exit when Y.V > 0 and then Advance; end loop;
         when 9 => pragma Assert (Y.V = 1 and then Advance);
         when others =>
            if Y.V = 2 then
               null;
            elsif Y.V = 1 and then Advance then
               N := 10;
            end if;
      end case;
      Put_Line ("c" & Case_Id'Image & ": ok");
   exception
      when Program_Error => Put_Line ("c" & Case_Id'Image & ": Program_Error");
   end Try_C;

   --  Unchanged

   function Pop (Q : in out null or Node) return Integer is
      V : constant Integer := Q.V;
   begin
      Q := Q.Next;
      return V;
   end Pop;
   G : null or Node;
   procedure Set_G (V : in out null or Node) is
   begin
      G := null;
      V := null;
   end Set_G;

begin
   for Case_Id in 1 .. 9 loop
      Try_A (Case_Id);
   end loop;
   for Case_Id in 1 .. 6 loop
      Try_B (Case_Id);
   end loop;
   for Case_Id in 1 .. 10 loop
      Try_C (Case_Id);
   end loop;

   Y := Node'(1, Node'(2, Node'(3, Node'(4, null))));
   begin
      N := Pop (Y.Next.Next) + Pop (Y.Next);
      Put_Line ("two calls: ok");
   exception
      when Program_Error => Put_Line ("two calls: Program_Error");
   end;
   G := Node'(1, Node'(2, null));
   begin
      Set_G (G.Next);
      Put_Line ("Set_G: ok");
   exception
      when Program_Error => Put_Line ("Set_G: Program_Error");
   end;
   L := null; R := null; X := null; S := null; Y := null; G := null;
end Opt_Pin_False_Positives;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: a 1: ok, length 3, R.A (1) = 1
--  OUTPUT: a 2: ok, length 3, R.A (1) = 1
--  OUTPUT: a 3: ok, length 3, R.A (1) = 1
--  OUTPUT: a 4: ok, length 3, R.A (1) = 1
--  OUTPUT: a 5: ok, length 4, R.A (1) = 2
--  OUTPUT: a 6: ok, length 4, R.A (1) = 1
--  OUTPUT: a 7: ok, length 4, R.A (1) = 1
--  OUTPUT: a 8: ok, length 3, R.A (1) = 1
--  OUTPUT: a 9: ok, length 4, R.A (1) = 2
--  OUTPUT: b 1: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: b 2: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: b 3: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: b 4: ok, X.K = ADD, S.Members.V = 2
--  OUTPUT: b 5: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: b 6: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: c 1: ok
--  OUTPUT: c 2: ok
--  OUTPUT: c 3: ok
--  OUTPUT: c 4: ok
--  OUTPUT: c 5: ok
--  OUTPUT: c 6: ok
--  OUTPUT: c 7: ok
--  OUTPUT: c 8: ok
--  OUTPUT: c 9: ok
--  OUTPUT: c 10: ok
--  OUTPUT: two calls: ok
--  OUTPUT: Set_G: Program_Error

--  TEST: run -gnatX0 -gnata -O2
--  VALGRIND
--  OUTPUT: a 1: ok, length 3, R.A (1) = 1
--  OUTPUT: a 2: ok, length 3, R.A (1) = 1
--  OUTPUT: a 3: ok, length 3, R.A (1) = 1
--  OUTPUT: a 4: ok, length 3, R.A (1) = 1
--  OUTPUT: a 5: ok, length 4, R.A (1) = 2
--  OUTPUT: a 6: ok, length 4, R.A (1) = 1
--  OUTPUT: a 7: ok, length 4, R.A (1) = 1
--  OUTPUT: a 8: ok, length 3, R.A (1) = 1
--  OUTPUT: a 9: ok, length 4, R.A (1) = 2
--  OUTPUT: b 1: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: b 2: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: b 3: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: b 4: ok, X.K = ADD, S.Members.V = 2
--  OUTPUT: b 5: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: b 6: ok, X.K = ADD, S.Members.V = 1
--  OUTPUT: c 1: ok
--  OUTPUT: c 2: ok
--  OUTPUT: c 3: ok
--  OUTPUT: c 4: ok
--  OUTPUT: c 5: ok
--  OUTPUT: c 6: ok
--  OUTPUT: c 7: ok
--  OUTPUT: c 8: ok
--  OUTPUT: c 9: ok
--  OUTPUT: c 10: ok
--  OUTPUT: two calls: ok
--  OUTPUT: Set_G: Program_Error
