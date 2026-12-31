--  Generic units that use optional types of types declared outside of them:
--  library-level instances (also of a generic unit holding an instance), a
--  formal type of an enclosing generic unit, bodies of generic subprograms,
--  and private types whose full view is frozen early

--  TEST: run -gnatX0
--  WITH: support/opt_gl_pk.ads support/opt_gl_g.ads support/opt_gl_g.adb
--  WITH: support/opt_gl_inst.ads support/opt_gl_wrap.ads
--  WITH: support/opt_gl_wi.ads support/opt_gl_formal.ads
--  VALGRIND
--  OUTPUT: inst  1 null  7  3 4  5
--  OUTPUT: wrap  1 null  7  3 4  5
--  OUTPUT: formal xyz uvw
--  OUTPUT:  3blk
--  OUTPUT:  3blk
--  OUTPUT: private  5 null
--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_gl_pk.ads support/opt_gl_g.ads support/opt_gl_g.adb
--  WITH: support/opt_gl_inst.ads support/opt_gl_wrap.ads
--  WITH: support/opt_gl_wi.ads support/opt_gl_formal.ads
--  VALGRIND
--  OUTPUT: inst  1 null  7  3 4  5
--  OUTPUT: wrap  1 null  7  3 4  5
--  OUTPUT: formal xyz uvw
--  OUTPUT:  3blk
--  OUTPUT:  3blk
--  OUTPUT: private  5 null

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Gl_Pk;   use Opt_Gl_Pk;
with Opt_Gl_Inst;
with Opt_Gl_Wi;
with Opt_Gl_Formal;

procedure Opt_Generic_Library is

   procedure Use_Inst is
      N : null or Integer;
      A : null or Integer;
   begin
      Opt_Gl_Inst.Swap (N);
      A := N;
      Opt_Gl_Inst.Swap (N);
      Opt_Gl_Inst.V := Shape'(Sides => 5);
      declare
         C : constant null or Num := Opt_Gl_Inst.Same_C (7);
         P : constant null or Point := Opt_Gl_Inst.Same_P (Point'(3, 4));
      begin
         Put_Line ("inst " & Integer'Image (A)
                   & (if N = null then " null " else " value ")
                   & Num'Image (C) & " " & Integer'Image (P.X)
                   & Integer'Image (P.Y) & " "
                   & Integer'Image (Opt_Gl_Inst.V.Sides));
      end;
      Opt_Gl_Inst.V := null;
   end Use_Inst;

   procedure Use_Wrap is
      N : null or Integer;
      A : null or Integer;
   begin
      Opt_Gl_Wi.I.Swap (N);
      A := N;
      Opt_Gl_Wi.I.Swap (N);
      Opt_Gl_Wi.I.V := Shape'(Sides => 5);
      declare
         C : constant null or Num := Opt_Gl_Wi.I.Same_C (7);
         P : constant null or Point := Opt_Gl_Wi.I.Same_P (Point'(3, 4));
      begin
         Put_Line ("wrap " & Integer'Image (A)
                   & (if N = null then " null " else " value ")
                   & Num'Image (C) & " " & Integer'Image (P.X)
                   & Integer'Image (P.Y) & " "
                   & Integer'Image (Opt_Gl_Wi.I.V.Sides));
      end;
      Opt_Gl_Wi.I.V := null;
   end Use_Wrap;

   --  A nested generic unit for a formal type of the enclosing one

   generic
      type F is private;
   package Out_G is
      generic
      package In_G is
         V : null or F;
      end In_G;
      package I is new In_G;
   end Out_G;

   package O1 is new Out_G (Opt_Gl_Formal.R);

   procedure Use_Formal is
   begin
      O1.I.V := Opt_Gl_Formal.R'(S => "xyz");
      Opt_Gl_Formal.J.V := Opt_Gl_Formal.R'(S => "uvw");
      Put_Line ("formal " & O1.I.V.S & " " & Opt_Gl_Formal.J.V.S);
      O1.I.V := null;
      Opt_Gl_Formal.J.V := null;
   end Use_Formal;

   --  The body of a generic subprogram

   procedure Use_Subprogram is
      type Q is record N : Integer := 2; end record;
      type R is record S : String (1 .. 3) := "abc"; end record;

      generic
         type F is private;
         Z : F;
      procedure P;

      procedure P is
         V : null or Q;
         W : null or F;
         U : null or R;
      begin
         V := Q'(N => 3);
         W := Z;
         U := R'(S => "blk");
         Put_Line (V.N'Image & U.S);
      end P;

      procedure PI is new P (Q, (N => 4));
   begin
      PI;
      PI;
   end Use_Subprogram;

   --  A private type whose full view is frozen by an expression function

   procedure Use_Private is
      package Pr is
         type T is private;
         function Mk return T;
         function N (X : T) return Integer;
      private
         type T is record A : Integer := 0; end record;
         function Mk return T is (A => 5);
         function N (X : T) return Integer is (X.A);
      end Pr;

      V : null or Pr.T;

      generic
      package G is
         W : null or Pr.T;
      end G;

      package I is new G;
   begin
      V := Pr.Mk;
      I.W := V;
      V := null;
      Put_Line ("private " & Integer'Image (Pr.N (I.W))
                & (if V = null then " null" else " value"));
   end Use_Private;

begin
   Use_Inst;
   Use_Wrap;
   Use_Formal;
   Use_Subprogram;
   Use_Private;
end Opt_Generic_Library;
