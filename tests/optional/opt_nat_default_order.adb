--  Review 4, item 1 (W1): a default actual that may release or replace an
--  optional object (F5, F6, F7) is evaluated before the name of the actual
--  that goes through the dereference of that optional object, as explicit
--  actuals are (F1 to F4), and the checks of that name are applied again
--  (review4/s/s04.adb: F5 (B => X.Left.B) wrote into released storage).
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization; with Ada.Exceptions;
procedure Opt_Nat_Default_Order is
   type Buf is array (1 .. 64) of Integer;
   type Node is record
      B    : Buf := (others => 0);
      Left : null or Node;
   end record;
   X : null or Node;
   function Mk return Node is (B => (others => 1), Left => Node'(B => (others => 2), Left => null));
   type Tg is new Ada.Finalization.Controlled with record I : Integer := 0; end record;
   function Repl_T return Tg is
   begin
      X := null;
      X := Mk;
      return (Ada.Finalization.Controlled with I => 1);
   end Repl_T;
   function Repl return Integer is
   begin
      X := null;
      X := Mk;
      return 1;
   end Repl;
   procedure F1 (T : Tg; B : in out Buf) is
   begin
      B := (others => 16#5A5A5A5A#);
   end F1;
   procedure F2 (B : in out Buf; T : Tg) is
   begin
      B := (others => 16#5A5A5A5A#);
   end F2;
   procedure F3 (C : in out Integer; B : in out Buf) is
   begin
      B := (others => 16#5A5A5A5A#);
   end F3;
   procedure F4 (B : in out Buf; C : in out Integer) is
   begin
      B := (others => 16#5A5A5A5A#);
   end F4;
   procedure F5 (D : Integer := Repl; B : in out Buf) is
   begin
      B := (others => 16#5A5A5A5A#);
   end F5;
   procedure F6 (B : in out Buf; D : Integer := Repl) is
   begin
      B := (others => 16#5A5A5A5A#);
   end F6;
   function Sum_In (B : Buf; D : Integer := Repl) return Integer is
      S : Integer := 0;
   begin
      for E of B loop
         S := S + E;
      end loop;
      return S;
   end Sum_In;
   procedure F7 (B : Buf := X.Left.B; D : Integer := Repl) is
   begin
      Put_Line ("F7:" & Integer'Image (B (1) + B (64)));
   end F7;
   A : array (1 .. 2) of Integer := (0, 0);
   function Sum return Integer is
      S : Integer := 0;
   begin
      for E of X.Left.B loop if E /= 2 then S := S + 1; end if; end loop;
      return S;
   end Sum;
begin
   for T in 1 .. 8 loop
      X := Mk;
      begin
         case T is
            when 1 => F1 (Repl_T, X.Left.B);
            when 2 => F2 (X.Left.B, Repl_T);
            when 3 => F3 (A (Repl), X.Left.B);
            when 4 => F4 (X.Left.B, A (Repl));
            when 5 => F5 (B => X.Left.B);
            when 6 => F6 (X.Left.B);
            when 7 => Put_Line ("Sum_In:" & Sum_In (X.Left.B)'Image);
            when others => F7;
         end case;
         Put_Line (T'Image & " done, changed (64 = written to the current X.Left) =" & Sum'Image);
      exception
         when E : others => Put_Line (T'Image & " exc " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
      end;
   end loop;
   X := null;
end Opt_Nat_Default_Order;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  2 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  3 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  4 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  5 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  6 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT: Sum_In: 128
--  OUTPUT:  7 done, changed (64 = written to the current X.Left) = 0
--  OUTPUT: F7: 4
--  OUTPUT:  8 done, changed (64 = written to the current X.Left) = 0

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  2 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  3 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  4 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  5 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT:  6 done, changed (64 = written to the current X.Left) = 64
--  OUTPUT: Sum_In: 128
--  OUTPUT:  7 done, changed (64 = written to the current X.Left) = 0
--  OUTPUT: F7: 4
--  OUTPUT:  8 done, changed (64 = written to the current X.Left) = 0
