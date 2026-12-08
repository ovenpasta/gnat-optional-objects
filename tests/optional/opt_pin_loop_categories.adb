--  Interference check (pins), review6 item 1: the scenarios of the other
--  opt_pin_* tests, with the interfering statement or condition directly in
--  the body of a loop (no block in between), where the review found that no
--  pin was taken at all. Each must give the same outcome as at statement
--  level, with no invalid access.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Containers.Vectors;
with Ada.Finalization;
with Opt_Pin_Imp_P;
with Opt_Pin_W7_P;
with Opt_Pin_W8_P;
procedure Opt_Pin_Loop_Categories is

   --  Sibling reads and stale pointers (opt_pin_sibling_bounds, _read,
   --  opt_pin_stale_cond, _case)

   subtype Len is Natural range 0 .. 5000;
   type Node (L : Len := 0) is record
      Name : String (1 .. L) := (others => 'n');
      Left : null or Node;
   end record;
   X : null or Node;
   function Mk (C : Character; N : Natural) return Node is
     (L => 1, Name => (others => C),
      Left => Node'(L => N, Name => (others => C), Left => null));
   function Repl return String is
   begin
      X := Mk ('B', 1);
      return "!";
   end Repl;
   function Repl_I return Integer is
   begin
      X := Mk ('B', 1);
      return 0;
   end Repl_I;
   function Cnt (S : String; Dummy : Integer) return String is (S);
   C : Boolean := True;
   K : Integer := 1;
   Y : Node;

   --  Aggregate target (opt_pin_aggregate_target)

   type Vec is array (Positive range <>) of Integer;
   type T (L : Len := 0) is record V : Vec (1 .. L); end record;
   type Cell is record O : null or T; end record;
   type Cells is array (1 .. 3) of Cell;
   Z : Cells;
   function F return Positive is (2);
   function Nuke return Integer is begin Z (2).O := null; return 7; end Nuke;

   --  Container part and access value (opt_pin_container_part,
   --  opt_pin_access_value)

   type Pay is record V : Integer := 0; B : String (1 .. 4) := "abcd"; end record;
   type Elem is record
      Id : Integer := 0;
      O  : null or Pay;
   end record;
   package Vecs is new Ada.Containers.Vectors (Positive, Elem);
   V : Vecs.Vector;
   procedure Upd (S : String; E : in out Elem) is
   begin
      E.O := null;
      Put_Line ("  Upd read " & S);
   end Upd;
   type Acc is access Elem;
   P : constant Acc := new Elem;

   --  Default actual (opt_pin_default_actual)

   type Arr is array (Positive range <>) of Integer;
   W : null or Arr;
   function Repl_W return Integer is
   begin
      W := null;
      W := Arr'(1 .. 2 => 7);
      return 1;
   end Repl_W;
   procedure F6 (C : in out Integer; D : Integer := Repl_W) is
   begin
      C := 16#5A5A#;
   end F6;

   VC : Opt_Pin_Imp_P.C;
   B  : Boolean;

   procedure Run (Case_Id : Positive) is
   begin
      for I in 1 .. 1 loop
         case Case_Id is
            when 1 =>
               Put_Line ("1 " & X.Left.Name & Repl);
            when 2 =>
               B := X.Left.Name = Repl;
            when 3 =>
               Put_Line ("3 " & Cnt ((if C then X.Left.Name else Y.Name), Repl_I));
            when 4 =>
               Put_Line ("4 " & Cnt ((case K is when 1 => X.Left.Name, when others => Y.Name), Repl_I));
            when 5 =>
               Z (F).O.V := (others => Nuke);
            when 6 =>
               Upd (V (1).O.B, V (1));
            when 7 =>
               Upd (P.O.B, P.all);
            when 8 =>
               F6 (W (500));
            when 9 =>
               Opt_Pin_Imp_P.X.Left.P := VC;
            when 10 =>
               Opt_Pin_W7_P.Y := Opt_Pin_W7_P.X;
            when 11 =>
               B := Opt_Pin_W8_P."=" (Opt_Pin_W8_P.O1, Opt_Pin_W8_P.O2);
            when 12 =>
               --  The left operand is read completely before the call: no
               --  pin is needed and there is no interference
               if X.Left.Name (1) = 'A' and then Repl_I = 0 then
                  null;
               end if;
            when others =>
               exit when Cnt (X.Left.Name, Repl_I) = "x";
         end case;
      end loop;
      Put_Line (Case_Id'Image & " done");
   exception
      when E : others =>
         Put_Line (Case_Id'Image & " " & Exception_Name (E));
   end Run;

begin
   V.Append (Elem'(Id => 1, O => null));
   for Case_Id in 1 .. 13 loop
      X := Mk ('A', 4000);
      Z := (others => (O => T'(L => 64, V => (others => 1))));
      V (1).O := Pay'(V => 5, B => "wxyz");
      P.O := Pay'(V => 5, B => "wxyz");
      W := Arr'(1 .. 1000 => 0);
      Opt_Pin_Imp_P.X :=
        Opt_Pin_Imp_P.Node'
          (P    => (Ada.Finalization.Controlled with Kill => False, Pad => (others => 'a')),
           Left => Opt_Pin_Imp_P.Node'
                     (P    => (Ada.Finalization.Controlled with Kill => True, Pad => (others => 'b')),
                      Left => null));
      Opt_Pin_W7_P.X :=
        Opt_Pin_W7_P.Node'(P => <>, Data => 1,
          Left => Opt_Pin_W7_P.Node'(P => <>, Data => 2, Left => null));
      Opt_Pin_W7_P.X.P.Kill := True;
      Opt_Pin_W8_P.O1 := Opt_Pin_W8_P.Node'(Data => 1, S => (others => 'a'));
      Opt_Pin_W8_P.O2 := Opt_Pin_W8_P.Node'(Data => 1, S => (others => 'a'));
      Run (Case_Id);
   end loop;
   X := null;
   Z := (others => (O => null));
   V.Clear;
   P.O := null;
   W := null;
   Opt_Pin_Imp_P.X := null;
   Opt_Pin_W7_P.X := null;
   Opt_Pin_W7_P.Y := null;
   Opt_Pin_W8_P.O1 := null;
   Opt_Pin_W8_P.O2 := null;
end Opt_Pin_Loop_Categories;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_imp_p.ads support/opt_pin_imp_p.adb
--  WITH: support/opt_pin_w7_p.ads support/opt_pin_w7_p.adb
--  WITH: support/opt_pin_w8_p.ads support/opt_pin_w8_p.adb
--  VALGRIND-ACCESS
--  OUTPUT:  1 PROGRAM_ERROR
--  OUTPUT:  2 PROGRAM_ERROR
--  OUTPUT:  3 PROGRAM_ERROR
--  OUTPUT:  4 PROGRAM_ERROR
--  OUTPUT:  5 PROGRAM_ERROR
--  OUTPUT:  6 PROGRAM_ERROR
--  OUTPUT:  7 PROGRAM_ERROR
--  OUTPUT:  8 PROGRAM_ERROR
--  OUTPUT:  9 PROGRAM_ERROR
--  OUTPUT:  10 PROGRAM_ERROR
--  OUTPUT:  11 PROGRAM_ERROR
--  OUTPUT:  12 done
--  OUTPUT:  13 PROGRAM_ERROR

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_imp_p.ads support/opt_pin_imp_p.adb
--  WITH: support/opt_pin_w7_p.ads support/opt_pin_w7_p.adb
--  WITH: support/opt_pin_w8_p.ads support/opt_pin_w8_p.adb
--  VALGRIND-ACCESS
--  OUTPUT:  1 PROGRAM_ERROR
--  OUTPUT:  2 PROGRAM_ERROR
--  OUTPUT:  3 PROGRAM_ERROR
--  OUTPUT:  4 PROGRAM_ERROR
--  OUTPUT:  5 PROGRAM_ERROR
--  OUTPUT:  6 PROGRAM_ERROR
--  OUTPUT:  7 PROGRAM_ERROR
--  OUTPUT:  8 PROGRAM_ERROR
--  OUTPUT:  9 PROGRAM_ERROR
--  OUTPUT:  10 PROGRAM_ERROR
--  OUTPUT:  11 PROGRAM_ERROR
--  OUTPUT:  12 done
--  OUTPUT:  13 PROGRAM_ERROR
