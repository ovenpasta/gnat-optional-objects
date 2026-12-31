--  "null or String (1 .. 3)": a value is converted to the constrained
--  subtype (length check, and the bounds of the subtype), wherever it is
--  assigned or passed. A qualified expression compares the bounds. The checks
--  and the bounds are those of "subtype O3 is String (1 .. 3)".

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Constr_Comp_Slide is
   Evals : Integer := 0;

   function Three return Integer is
   begin
      Evals := Evals + 1;
      return 3;
   end Three;

   subtype OS is null or String;
   subtype O3 is null or String (1 .. Three);
   subtype P3 is OS (1 .. 3);

   function Make (First : Integer; S : String) return OS is
      T : constant String (First .. First + S'Length - 1) := S;
   begin
      return T;
   end Make;

   procedure Show (Label : String; V : O3) is
   begin
      if V = null then
         Put_Line (Label & " null");
      else
         Put_Line
           (Label & String'(V)'First'Image & String'(V)'Last'Image
            & " " & String'(V));
      end if;
   end Show;

   procedure Change (V : in out O3) is
   begin
      Show ("in", V);
      V := Make (7, "new");
   end Change;

   procedure Set (V : out O3; To : OS) is
   begin
      V := To;
   end Set;

   function Pass (V : OS) return O3 is (V);

   function Choose (I : Integer; V : OS) return O3 is
     (case I is when 1 => V, when 2 => "lit", when others => null);

   type Rec is record
      C : O3 := Make (6, "dfl");
   end record;

   X : O3 := Make (4, "obj");
   Y : OS := Make (5, "yyy");
   Z : Rec;
   Q : P3 := Make (2, "ind");
   D : null or String (1 .. 3) := Make (8, "dir");
begin
   Show ("object", X);
   Show ("indication", Q);
   Show ("direct", D);
   X := Make (5, "asg");
   Show ("assign", X);
   Show ("actual", Make (9, "act"));
   Change (X);
   Show ("in out", X);
   Set (X, Y);
   Show ("out", X);
   Change (Y);
   Show ("copy", Y);
   Show ("result", Pass (Make (2, "res")));
   Show ("default", Z.C);
   Show ("aggregate", Rec'(C => Make (3, "agg")).C);
   Show ("conversion", O3 (Make (3, "cnv")));
   Show ("if", (if Evals = 1 then Make (3, "iff") else X));
   Show ("if copy", (if Evals = 1 then X else Make (3, "iff")));
   Show ("case 1", Choose (1, Make (4, "alt")));
   Show ("case 2", Choose (2, null));
   Show ("case 3", Choose (3, "abc"));
   X := null;
   Show ("null", X);

   for K in 1 .. 10 loop
      begin
         case K is
            when 1 => X := Make (1, "four");
            when 2 => Show ("bad", Make (1, "ab"));
            when 3 => X := Pass (Make (1, "ab"));
            when 4 => X := O3'(Make (2, "qua"));
            when 5 => X := O3 (Make (2, "ab"));
            when 6 => Z := (C => Make (1, "ab"));
            when 7 => Set (X, Make (1, "four"));
            when 8 => X := Choose (1, Make (1, "four"));
            when 9 => Y := Make (1, "four"); Change (Y);
            when others => X := "abcd";
         end case;

         Put_Line ("no exception" & K'Image);
      exception
         when Constraint_Error =>
            Put_Line ("CE" & K'Image);
      end;
   end loop;
   Show ("unchanged", X);
   Show ("unchanged", Z.C);
   Put_Line ("evaluations" & Evals'Image);
end Opt_Constr_Comp_Slide;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: object 1 3 obj
--  OUTPUT: indication 1 3 ind
--  OUTPUT: direct 1 3 dir
--  OUTPUT: assign 1 3 asg
--  OUTPUT: actual 1 3 act
--  OUTPUT: in 1 3 asg
--  OUTPUT: in out 1 3 new
--  OUTPUT: out 1 3 yyy
--  OUTPUT: in 1 3 yyy
--  OUTPUT: copy 1 3 new
--  OUTPUT: result 1 3 res
--  OUTPUT: default 1 3 dfl
--  OUTPUT: aggregate 1 3 agg
--  OUTPUT: conversion 1 3 cnv
--  OUTPUT: if 1 3 iff
--  OUTPUT: if copy 1 3 yyy
--  OUTPUT: case 1 1 3 alt
--  OUTPUT: case 2 1 3 lit
--  OUTPUT: case 3 null
--  OUTPUT: null null
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
--  OUTPUT: CE 8
--  OUTPUT: CE 9
--  OUTPUT: CE 10
--  OUTPUT: unchanged null
--  OUTPUT: unchanged 1 3 dfl
--  OUTPUT: evaluations 1
--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  VALGRIND
--  OUTPUT: object 1 3 obj
--  OUTPUT: indication 1 3 ind
--  OUTPUT: direct 1 3 dir
--  OUTPUT: assign 1 3 asg
--  OUTPUT: actual 1 3 act
--  OUTPUT: in 1 3 asg
--  OUTPUT: in out 1 3 new
--  OUTPUT: out 1 3 yyy
--  OUTPUT: in 1 3 yyy
--  OUTPUT: copy 1 3 new
--  OUTPUT: result 1 3 res
--  OUTPUT: default 1 3 dfl
--  OUTPUT: aggregate 1 3 agg
--  OUTPUT: conversion 1 3 cnv
--  OUTPUT: if 1 3 iff
--  OUTPUT: if copy 1 3 yyy
--  OUTPUT: case 1 1 3 alt
--  OUTPUT: case 2 1 3 lit
--  OUTPUT: case 3 null
--  OUTPUT: null null
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
--  OUTPUT: CE 8
--  OUTPUT: CE 9
--  OUTPUT: CE 10
--  OUTPUT: unchanged null
--  OUTPUT: unchanged 1 3 dfl
--  OUTPUT: evaluations 1
--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: object 1 3 obj
--  OUTPUT: indication 1 3 ind
--  OUTPUT: direct 1 3 dir
--  OUTPUT: assign 1 3 asg
--  OUTPUT: actual 1 3 act
--  OUTPUT: in 1 3 asg
--  OUTPUT: in out 1 3 new
--  OUTPUT: out 1 3 yyy
--  OUTPUT: in 1 3 yyy
--  OUTPUT: copy 1 3 new
--  OUTPUT: result 1 3 res
--  OUTPUT: default 1 3 dfl
--  OUTPUT: aggregate 1 3 agg
--  OUTPUT: conversion 1 3 cnv
--  OUTPUT: if 1 3 iff
--  OUTPUT: if copy 1 3 yyy
--  OUTPUT: case 1 1 3 alt
--  OUTPUT: case 2 1 3 lit
--  OUTPUT: case 3 null
--  OUTPUT: null null
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
--  OUTPUT: CE 8
--  OUTPUT: CE 9
--  OUTPUT: CE 10
--  OUTPUT: unchanged null
--  OUTPUT: unchanged 1 3 dfl
--  OUTPUT: evaluations 1
