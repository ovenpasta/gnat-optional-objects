--  Membership tests of an optional object in null or S, S being constrained:
--  null belongs to it, and the values that satisfy the constraint

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Constr_Comp_Member is
   subtype OS is null or String;
   subtype O3 is null or String (1 .. 3);
   subtype Q3 is null or String (2 .. 4);
   subtype P3 is null or String (1 .. 3)
     with Dynamic_Predicate => P3 = null or else P3 /= "bad";

   type Rec (D : Integer) is record
      V : Integer;
   end record;
   subtype OA is null or Rec;
   subtype R4 is null or Rec (4);
   subtype R5 is null or Rec (5);
   subtype S4 is Rec (4);
   subtype T4 is null or S4;

   Calls : Integer := 0;

   function F (N : Natural) return OS is
   begin
      Calls := Calls + 1;
      return (if N = 0 then null else String'(1 .. N => 'x'));
   end F;

   procedure Show (Label : String; A, B, C, D : Boolean) is
   begin
      Put_Line (Label & " " & A'Image & " " & B'Image & " " & C'Image
                & " " & D'Image);
   end Show;

   X  : constant O3 := "xyz";
   Y2 : constant OS := "ab";
   Y3 : constant OS := "abc";
   W  : constant Q3 := "abc";
   N  : constant OS := null;
   B  : constant OS := "bad";
   R  : constant OA := Rec'(4, 1);
   T  : constant R4 := Rec'(4, 2);
   Z  : constant OA := null;
begin
   Show ("in", X in O3, Y2 in O3, Y3 in O3, N in O3);
   Show ("bounds", W in O3, X in Q3, W in OS, W in Q3);
   Show ("not in", X not in O3, Y2 not in O3, Y3 not in O3, N not in O3);
   Show ("choices", X in O3 | null, Y2 in null | O3, Y2 in Q3 | O3,
         W in O3 | Q3);
   Show ("record", R in R5, T in R5, Z in R5, R in R4);
   Show ("record", R in T4, R not in R5, R in null | R5, T in R4);
   Show ("predicate", Y3 in P3, Y2 in P3, B in P3, N in P3);
   Show ("function", F (3) in O3, F (2) in O3, F (0) in O3, F (2) not in O3);
   Put_Line ("calls" & Calls'Image);
end Opt_Constr_Comp_Member;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: in TRUE FALSE TRUE TRUE
--  OUTPUT: bounds FALSE FALSE TRUE TRUE
--  OUTPUT: not in FALSE TRUE FALSE FALSE
--  OUTPUT: choices TRUE FALSE FALSE TRUE
--  OUTPUT: record FALSE FALSE TRUE TRUE
--  OUTPUT: record TRUE TRUE FALSE TRUE
--  OUTPUT: predicate TRUE FALSE FALSE TRUE
--  OUTPUT: function TRUE FALSE TRUE TRUE
--  OUTPUT: calls 4

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  VALGRIND
--  OUTPUT: in TRUE FALSE TRUE TRUE
--  OUTPUT: bounds FALSE FALSE TRUE TRUE
--  OUTPUT: not in FALSE TRUE FALSE FALSE
--  OUTPUT: choices TRUE FALSE FALSE TRUE
--  OUTPUT: record FALSE FALSE TRUE TRUE
--  OUTPUT: record TRUE TRUE FALSE TRUE
--  OUTPUT: predicate TRUE FALSE FALSE TRUE
--  OUTPUT: function TRUE FALSE TRUE TRUE
--  OUTPUT: calls 4

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: in TRUE FALSE TRUE TRUE
--  OUTPUT: bounds FALSE FALSE TRUE TRUE
--  OUTPUT: not in FALSE TRUE FALSE FALSE
--  OUTPUT: choices TRUE FALSE FALSE TRUE
--  OUTPUT: record FALSE FALSE TRUE TRUE
--  OUTPUT: record TRUE TRUE FALSE TRUE
--  OUTPUT: predicate TRUE FALSE FALSE TRUE
--  OUTPUT: function TRUE FALSE TRUE TRUE
--  OUTPUT: calls 4
