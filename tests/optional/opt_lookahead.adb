--  The token sequence NULL OR is legal Ada today when it starts an
--  expression whose left operand is the literal null, with a user-defined
--  "or" taking an access type. Check that the null-inclusion lookahead
--  never fires in such expression contexts, with and without -gnatX0,
--  including contexts next to the places where NULL OR is now parsed as a
--  null inclusion (after ":=", inside constraints, after RETURN etc.).
--  (Range bounds are simple expressions, so NULL OR needs parentheses
--  there and cannot follow ".." or start a discrete range unparenthesized.)

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Lookahead is
   type Cell is record
      V : Integer;
   end record;
   type Ptr is access all Cell;

   function "or" (L : Ptr; R : Boolean) return Boolean is
     (L /= null or else R);

   type DR (B : Boolean := null or True) is record
      F : Boolean := null or False;
   end record;

   type BA is array (Boolean range <>) of Integer;

   generic
      G : Boolean := null or True;
   package Gen is
      Val : constant Boolean := G;
   end Gen;

   package Inst is new Gen (null or False);
   package Inst2 is new Gen;

   subtype S is DR (null or False);
   type DR2 is new DR (null or True);

   X1 : Boolean := null or True;
   X2 : constant Boolean := (null or False);
   X3 : DR (null or False);
   X4 : DR (B => null or True);
   X5 : BA ((null or False) .. True) := (others => 7);
   X6 : constant Boolean := Boolean'(null or True);
   X7 : access DR := new DR (null or True);
   X8 : S;
   X9 : DR2;

   function Ret return Boolean is
   begin
      return null or True;
   end Ret;

   function Expr_Fun return Boolean is (null or False);

   function Dflt (B : Boolean := null or True) return Boolean is (B);

   function Cond (K : Integer) return Boolean is
     (case K is when 1 => null or True, when others => null or False);

   function Decl_Expr return Boolean is
     (declare
        D : constant Boolean := null or True;
      begin
        D);

   function Quant return Boolean is
     (for all I in 1 .. 2 => null or True);

   procedure Check (Msg : String; B : Boolean) is
   begin
      Put_Line (Msg & " " & B'Image);
   end Check;

   Count : Integer := 0;
begin
   if null or True then
      Count := Count + 1;
   end if;

   while null or Count < 3 loop
      Count := Count + 1;
   end loop;

   for B in (null or False) .. True loop
      Count := Count + 1;
   end loop;

   pragma Assert (null or True);

   declare
      Local : Boolean := null or True;
   begin
      Check ("local", Local);
   end;

   Check ("x1", X1);
   Check ("x2", X2);
   Check ("x3", X3.B);
   Check ("x4", X4.B);
   Check ("x5", X5 (False) = 7);
   Check ("x6", X6);
   Check ("x7", X7.B);
   Check ("x8", X8.B);
   Check ("x9", X9.B);
   Check ("f", X3.F);
   Check ("inst", Inst.Val);
   Check ("inst2", Inst2.Val);
   Check ("ret", Ret);
   Check ("expr", Expr_Fun);
   Check ("dflt", Dflt);
   Check ("cond", Cond (1) and not Cond (2));
   Check ("decl", Decl_Expr);
   Check ("quant", Quant);
   Check ("slice", X5 ((null or False) .. True) = (7, 7));
   Put_Line ("count" & Count'Image);
end Opt_Lookahead;

--  TEST: run -gnat2022
--  OUTPUT: local TRUE
--  OUTPUT: x1 TRUE
--  OUTPUT: x2 FALSE
--  OUTPUT: x3 FALSE
--  OUTPUT: x4 TRUE
--  OUTPUT: x5 TRUE
--  OUTPUT: x6 TRUE
--  OUTPUT: x7 TRUE
--  OUTPUT: x8 FALSE
--  OUTPUT: x9 TRUE
--  OUTPUT: f FALSE
--  OUTPUT: inst FALSE
--  OUTPUT: inst2 TRUE
--  OUTPUT: ret TRUE
--  OUTPUT: expr FALSE
--  OUTPUT: dflt TRUE
--  OUTPUT: cond TRUE
--  OUTPUT: decl TRUE
--  OUTPUT: quant TRUE
--  OUTPUT: slice TRUE
--  OUTPUT: count 5

--  TEST: run -gnat2022 -gnatX0
--  OUTPUT: local TRUE
--  OUTPUT: x1 TRUE
--  OUTPUT: x2 FALSE
--  OUTPUT: x3 FALSE
--  OUTPUT: x4 TRUE
--  OUTPUT: x5 TRUE
--  OUTPUT: x6 TRUE
--  OUTPUT: x7 TRUE
--  OUTPUT: x8 FALSE
--  OUTPUT: x9 TRUE
--  OUTPUT: f FALSE
--  OUTPUT: inst FALSE
--  OUTPUT: inst2 TRUE
--  OUTPUT: ret TRUE
--  OUTPUT: expr FALSE
--  OUTPUT: dflt TRUE
--  OUTPUT: cond TRUE
--  OUTPUT: decl TRUE
--  OUTPUT: quant TRUE
--  OUTPUT: slice TRUE
--  OUTPUT: count 5
