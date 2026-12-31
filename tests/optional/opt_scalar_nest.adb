--  Equalities of scalar optionals nested in other constructs (the operands
--  are evaluated once, and only when the equality is evaluated), and the
--  user-defined "=" of a scalar type

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Nest is
   N : Natural := 0;
   function F (V : null or Integer) return null or Integer is
   begin
      N := N + 1;
      return V;
   end F;
   function G (V : Integer) return Integer is
   begin
      N := N + 1;
      return V;
   end G;
   procedure Show (S : String; B : Boolean) is
   begin
      Put_Line (S & " " & B'Image & N'Image);
      N := 0;
   end Show;

   X, Y : null or Integer := 5;
   T, U : Boolean;

   function Ex return Boolean is (X = 5 and then F (X) = G (5));
   procedure Def (B : Boolean := X = 5 and then F (X) = G (5)) is
   begin
      Show ("default", B);
   end Def;
   procedure Pre (V : null or Integer)
     with Pre  => F (V) = G (5) and then V = 5,
          Post => V = 5 and then 5 = V;
   procedure Pre (V : null or Integer) is
   begin
      Show ("pre", V = 5);
   end Pre;
   subtype Five is Integer with Dynamic_Predicate => Five = X or else F (X) = 5;
   type Arr is array (1 .. 3) of null or Integer;
   A : Arr := (others => 5);

   generic
      V : Integer;
   procedure Gen;
   procedure Gen is
      B : constant Boolean := X = V and then X = V;
   begin
      Show ("generic", B and then (V = X or else X /= V)
                       and then not (X /= V));
   end Gen;
   procedure Inst is new Gen (5);

   --  A user-defined primitive "=" of the scalar type is used by the direct
   --  comparisons, not by the equality of an enclosing array or record

   package P is
      type Color is (Red, Green);
      function "=" (L, R : Color) return Boolean;
   end P;

   package body P is
      function "=" (L, R : Color) return Boolean is
      begin
         N := N + 1;
         return False;
      end "=";
   end P;

   use P;
   C, D : null or Color := Red;
   type Colors is array (1 .. 2) of null or Color;
   type Box is record
      C : null or Color;
   end record;
   CA, CB : constant Colors := (others => Green);
   BA, BB : constant Box := (C => Green);

   generic
   procedure Gen_User;
   procedure Gen_User is
   begin
      Show ("generic user =", C = D or else C = Red);
   end Gen_User;
   procedure Inst_User is new Gen_User;
begin
   Show ("and then", X = 5 and then X = 5);
   Show ("or else", X = 5 or else X = 5);
   Show ("not", not (X = 5) and then X /= 5);
   Show ("ne", X /= 5);
   Show ("swapped", 5 = X and then 5 = X);
   Show ("W=W", X = Y and then X = 5);
   Show ("null", X = null or else X = 5);
   Show ("three", X = 5 and then X = 5 and then X = 5);
   Show ("three or", X = 4 or else 4 = X or else X = 5);
   Show ("calls", F (X) = G (5) and then F (X) = G (5));
   T := N > 99;
   Show ("lazy F=G", T and then F (X) = G (5));
   Show ("lazy G=F", T and then G (5) /= F (X));
   Show ("lazy W=F", T and then F (X) = F (Y));
   Show ("lazy or", not T or else F (X) = G (5));
   Show ("if expr", (if X = 5 and then F (X) = G (5) then X = 5 else X = 1));
   Show ("case expr",
         (case N is when 0 => X = 5 and then F (X) = 5,
                    when others => X = 1 and then X = 1));
   Show ("quantified",
         (for all I in A'Range => A (I) = 5 and then A (I) = G (5)));
   Show ("quantified 2", (for some I in A'Range => F (A (I)) = 5));
   declare
      B : constant Boolean := X = 5 and then F (X) = G (5);
   begin
      Show ("decl", B);
   end;
   Show ("declare expr",
         (declare C : constant Boolean := F (X) = 5 and then X = 5; begin C));
   Show ("expr function", Ex);
   Def;
   Def;
   Pre (X);
   declare
      Z : constant Five := 5;
   begin
      Show ("predicate", Z = 5 and then Z in Five);
   end;
   pragma Assert (X = 5 and then F (X) = G (5));
   Show ("assert", True);
   U := False;
   while F (X) = G (5) and then not U loop
      U := True;
   end loop;
   Show ("while", U);
   loop
      exit when F (X) = G (5) and then X = 5;
   end loop;
   Show ("exit when", True);
   Inst;
   Show ("user =", C = D);
   Show ("user /=", C /= D);
   Show ("user = value", C = Red);
   Show ("user value /=", Red /= C);
   Show ("user and then", C = D and then C = D);
   Show ("array of user", CA = CB);
   Show ("record of user", BA = BB);
   Inst_User;
   C := null;
   Show ("user null", C = D);
   Show ("user null value", C = Red);

   X := null;
   Show ("null and then", X = 5 and then X = 5);
   Show ("null or", X /= 5 or else X = 5);
   Show ("null calls", F (X) = G (5) and then F (X) = G (5));
end Opt_Scalar_Nest;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: and then TRUE 0
--  OUTPUT: or else TRUE 0
--  OUTPUT: not FALSE 0
--  OUTPUT: ne FALSE 0
--  OUTPUT: swapped TRUE 0
--  OUTPUT: W=W TRUE 0
--  OUTPUT: null TRUE 0
--  OUTPUT: three TRUE 0
--  OUTPUT: three or TRUE 0
--  OUTPUT: calls TRUE 4
--  OUTPUT: lazy F=G FALSE 0
--  OUTPUT: lazy G=F FALSE 0
--  OUTPUT: lazy W=F FALSE 0
--  OUTPUT: lazy or TRUE 0
--  OUTPUT: if expr TRUE 2
--  OUTPUT: case expr TRUE 1
--  OUTPUT: quantified TRUE 3
--  OUTPUT: quantified 2 TRUE 1
--  OUTPUT: decl TRUE 2
--  OUTPUT: declare expr TRUE 1
--  OUTPUT: expr function TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: pre TRUE 0
--  OUTPUT: predicate TRUE 0
--  OUTPUT: assert TRUE 0
--  OUTPUT: while TRUE 4
--  OUTPUT: exit when TRUE 2
--  OUTPUT: generic TRUE 0
--  OUTPUT: user = FALSE 1
--  OUTPUT: user /= TRUE 1
--  OUTPUT: user = value FALSE 1
--  OUTPUT: user value /= TRUE 1
--  OUTPUT: user and then FALSE 1
--  OUTPUT: array of user TRUE 0
--  OUTPUT: record of user TRUE 0
--  OUTPUT: generic user = FALSE 2
--  OUTPUT: user null FALSE 0
--  OUTPUT: user null value FALSE 0
--  OUTPUT: null and then FALSE 0
--  OUTPUT: null or TRUE 0
--  OUTPUT: null calls FALSE 2
--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: and then TRUE 0
--  OUTPUT: or else TRUE 0
--  OUTPUT: not FALSE 0
--  OUTPUT: ne FALSE 0
--  OUTPUT: swapped TRUE 0
--  OUTPUT: W=W TRUE 0
--  OUTPUT: null TRUE 0
--  OUTPUT: three TRUE 0
--  OUTPUT: three or TRUE 0
--  OUTPUT: calls TRUE 4
--  OUTPUT: lazy F=G FALSE 0
--  OUTPUT: lazy G=F FALSE 0
--  OUTPUT: lazy W=F FALSE 0
--  OUTPUT: lazy or TRUE 0
--  OUTPUT: if expr TRUE 2
--  OUTPUT: case expr TRUE 1
--  OUTPUT: quantified TRUE 3
--  OUTPUT: quantified 2 TRUE 1
--  OUTPUT: decl TRUE 2
--  OUTPUT: declare expr TRUE 1
--  OUTPUT: expr function TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: pre TRUE 0
--  OUTPUT: predicate TRUE 0
--  OUTPUT: assert TRUE 0
--  OUTPUT: while TRUE 4
--  OUTPUT: exit when TRUE 2
--  OUTPUT: generic TRUE 0
--  OUTPUT: user = FALSE 1
--  OUTPUT: user /= TRUE 1
--  OUTPUT: user = value FALSE 1
--  OUTPUT: user value /= TRUE 1
--  OUTPUT: user and then FALSE 1
--  OUTPUT: array of user TRUE 0
--  OUTPUT: record of user TRUE 0
--  OUTPUT: generic user = FALSE 2
--  OUTPUT: user null FALSE 0
--  OUTPUT: user null value FALSE 0
--  OUTPUT: null and then FALSE 0
--  OUTPUT: null or TRUE 0
--  OUTPUT: null calls FALSE 2
--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: and then TRUE 0
--  OUTPUT: or else TRUE 0
--  OUTPUT: not FALSE 0
--  OUTPUT: ne FALSE 0
--  OUTPUT: swapped TRUE 0
--  OUTPUT: W=W TRUE 0
--  OUTPUT: null TRUE 0
--  OUTPUT: three TRUE 0
--  OUTPUT: three or TRUE 0
--  OUTPUT: calls TRUE 4
--  OUTPUT: lazy F=G FALSE 0
--  OUTPUT: lazy G=F FALSE 0
--  OUTPUT: lazy W=F FALSE 0
--  OUTPUT: lazy or TRUE 0
--  OUTPUT: if expr TRUE 2
--  OUTPUT: case expr TRUE 1
--  OUTPUT: quantified TRUE 3
--  OUTPUT: quantified 2 TRUE 1
--  OUTPUT: decl TRUE 2
--  OUTPUT: declare expr TRUE 1
--  OUTPUT: expr function TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: pre TRUE 0
--  OUTPUT: predicate TRUE 0
--  OUTPUT: assert TRUE 0
--  OUTPUT: while TRUE 4
--  OUTPUT: exit when TRUE 2
--  OUTPUT: generic TRUE 0
--  OUTPUT: user = FALSE 1
--  OUTPUT: user /= TRUE 1
--  OUTPUT: user = value FALSE 1
--  OUTPUT: user value /= TRUE 1
--  OUTPUT: user and then FALSE 1
--  OUTPUT: array of user TRUE 0
--  OUTPUT: record of user TRUE 0
--  OUTPUT: generic user = FALSE 2
--  OUTPUT: user null FALSE 0
--  OUTPUT: user null value FALSE 0
--  OUTPUT: null and then FALSE 0
--  OUTPUT: null or TRUE 0
--  OUTPUT: null calls FALSE 2
--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: and then TRUE 0
--  OUTPUT: or else TRUE 0
--  OUTPUT: not FALSE 0
--  OUTPUT: ne FALSE 0
--  OUTPUT: swapped TRUE 0
--  OUTPUT: W=W TRUE 0
--  OUTPUT: null TRUE 0
--  OUTPUT: three TRUE 0
--  OUTPUT: three or TRUE 0
--  OUTPUT: calls TRUE 4
--  OUTPUT: lazy F=G FALSE 0
--  OUTPUT: lazy G=F FALSE 0
--  OUTPUT: lazy W=F FALSE 0
--  OUTPUT: lazy or TRUE 0
--  OUTPUT: if expr TRUE 2
--  OUTPUT: case expr TRUE 1
--  OUTPUT: quantified TRUE 3
--  OUTPUT: quantified 2 TRUE 1
--  OUTPUT: decl TRUE 2
--  OUTPUT: declare expr TRUE 1
--  OUTPUT: expr function TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: pre TRUE 2
--  OUTPUT: predicate TRUE 0
--  OUTPUT: assert TRUE 2
--  OUTPUT: while TRUE 4
--  OUTPUT: exit when TRUE 2
--  OUTPUT: generic TRUE 0
--  OUTPUT: user = FALSE 1
--  OUTPUT: user /= TRUE 1
--  OUTPUT: user = value FALSE 1
--  OUTPUT: user value /= TRUE 1
--  OUTPUT: user and then FALSE 1
--  OUTPUT: array of user TRUE 0
--  OUTPUT: record of user TRUE 0
--  OUTPUT: generic user = FALSE 2
--  OUTPUT: user null FALSE 0
--  OUTPUT: user null value FALSE 0
--  OUTPUT: null and then FALSE 0
--  OUTPUT: null or TRUE 0
--  OUTPUT: null calls FALSE 2
--  TEST: run -gnatX0 -O2 -gnatVa -gnata
--  VALGRIND
--  OUTPUT: and then TRUE 0
--  OUTPUT: or else TRUE 0
--  OUTPUT: not FALSE 0
--  OUTPUT: ne FALSE 0
--  OUTPUT: swapped TRUE 0
--  OUTPUT: W=W TRUE 0
--  OUTPUT: null TRUE 0
--  OUTPUT: three TRUE 0
--  OUTPUT: three or TRUE 0
--  OUTPUT: calls TRUE 4
--  OUTPUT: lazy F=G FALSE 0
--  OUTPUT: lazy G=F FALSE 0
--  OUTPUT: lazy W=F FALSE 0
--  OUTPUT: lazy or TRUE 0
--  OUTPUT: if expr TRUE 2
--  OUTPUT: case expr TRUE 1
--  OUTPUT: quantified TRUE 3
--  OUTPUT: quantified 2 TRUE 1
--  OUTPUT: decl TRUE 2
--  OUTPUT: declare expr TRUE 1
--  OUTPUT: expr function TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: default TRUE 2
--  OUTPUT: pre TRUE 2
--  OUTPUT: predicate TRUE 0
--  OUTPUT: assert TRUE 2
--  OUTPUT: while TRUE 4
--  OUTPUT: exit when TRUE 2
--  OUTPUT: generic TRUE 0
--  OUTPUT: user = FALSE 1
--  OUTPUT: user /= TRUE 1
--  OUTPUT: user = value FALSE 1
--  OUTPUT: user value /= TRUE 1
--  OUTPUT: user and then FALSE 1
--  OUTPUT: array of user TRUE 0
--  OUTPUT: record of user TRUE 0
--  OUTPUT: generic user = FALSE 2
--  OUTPUT: user null FALSE 0
--  OUTPUT: user null value FALSE 0
--  OUTPUT: null and then FALSE 0
--  OUTPUT: null or TRUE 0
--  OUTPUT: null calls FALSE 2
