--  Values qualified by another optional subtype than that of the target: they
--  are converted to the constrained subtype of the target in every context,
--  as the same values without null are

with Ada.Finalization;
with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Constr_Comp_Qualif is
   subtype OS is null or String;
   subtype O2 is null or String (1 .. 2);
   subtype O3 is null or String (1 .. 3);
   subtype Q3 is null or String (5 .. 7);

   type Rec (D : Integer) is new Ada.Finalization.Controlled with record
      V : Integer;
   end record;
   subtype R4 is null or Rec (4);
   subtype R5 is null or Rec (5);

   type Vec is array (Integer range <>) of Integer;
   type Vecs is array (1 .. 2) of null or Vec (1 .. 2);

   type Holder is record
      C : O3;
   end record;
   type Pair is array (1 .. 2) of O3;

   I   : constant Integer := Integer'Value ("1");
   Abc : constant String (5 .. 7) := "abc";
   Ab  : constant String := "ab";
   V4  : constant Rec := (Ada.Finalization.Controlled with 4, 1);
   V5  : constant Rec := (Ada.Finalization.Controlled with 5, 2);

   procedure Show (X : OS) is
   begin
      if X = null then
         Put_Line ("null");
      else
         Put_Line (X'First'Image & X'Last'Image & " " & String'(X));
      end if;
   end Show;

   procedure Default (X : O3 := Q3'(Abc)) is
   begin
      Show (X);
   end Default;

   function Extended return O3 is
   begin
      return R : O3 := OS'(Abc) do
         null;
      end return;
   end Extended;

   function Extended_2 return O3 is
   begin
      return R : O3 := O2'(Ab) do
         null;
      end return;
   end Extended_2;

   function Declared (V : Rec) return R5 is
   begin
      return R : R5 :=
        (declare Y : constant Integer := 1; begin R4 (R4'(V)))
      do
         null;
      end return;
   end Declared;

   procedure Slide is
      A : O3 := Q3'(Abc);
      B : constant O3 := OS'(Q3'(Abc));
      C : Q3;
      H : Holder := (C => Q3'(Abc));
      P : Pair := (Q3'(Abc), (if I = 1 then OS'(Abc) else null));
      X : R5 := R5'(V5);
      W : constant Vecs :=
        (for K in 1 .. 2 => Vec'(Vec'(5 => K, 6 => 2)));
   begin
      Show (A);
      Show (B);
      C := O3'("xyz");
      Show (C);
      Show (H.C);
      Show (P (1));
      Show (P (2));
      A := null;
      A := Q3'(Abc);
      Show (A);
      H := (C => Q3'("hhh"));
      Show (H.C);
      Default;
      Show (Extended);
      X := R5'(V5);
      Put_Line (X.D'Image & W (2)'First'Image & W (2) (1)'Image);
   end Slide;

   procedure Bad (K : Integer) is
   begin
      case K is
         when 1 =>
            declare
               Z : constant O3 := O2'("ab");
            begin
               Show (Z);
            end;
         when 2 =>
            declare
               Z : constant O3 := OS'(O2'(Ab));
            begin
               Show (Z);
            end;
         when 3 =>
            declare
               X : R5;
            begin
               X := R4'(V4);
               Put_Line (X.D'Image);
            end;
         when 4 =>
            declare
               H : constant Holder := (C => O2'(Ab));
            begin
               Show (H.C);
            end;
         when 5 =>
            declare
               P : constant Pair := (others => OS'(Ab));
            begin
               Show (P (1));
            end;
         when 6 => Default (O2'(Ab));
         when 7 => Show (Extended_2);
         when 8 => Show ((if Declared (V4) = null then "null" else "bad"));
         when others =>

            --  The branch that raises is known statically

            declare
               P : constant Pair :=
                 (others => (if I = 1 then Ab else String'("ab")));
            begin
               Show (P (1));
            end;
      end case;
   end Bad;
begin
   Slide;

   for K in 1 .. 9 loop
      begin
         Bad (K);
         Put_Line ("no exception" & K'Image);
      exception
         when Constraint_Error =>
            Put_Line ("CE" & K'Image);
      end;
   end loop;
end Opt_Constr_Comp_Qualif;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  5 7 xyz
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 hhh
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  5 1 2
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
--  OUTPUT: CE 8
--  OUTPUT: CE 9

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  VALGRIND
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  5 7 xyz
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 hhh
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  5 1 2
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
--  OUTPUT: CE 8
--  OUTPUT: CE 9

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  5 7 xyz
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 hhh
--  OUTPUT:  1 3 abc
--  OUTPUT:  1 3 abc
--  OUTPUT:  5 1 2
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
--  OUTPUT: CE 8
--  OUTPUT: CE 9
