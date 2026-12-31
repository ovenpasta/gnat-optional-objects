--  A static value that does not belong to the scalar subtype of an optional
--  target is legal (RM 4.9(34,35): only the range of the base type matters),
--  with a warning and Constraint_Error at run time, as for a target of that
--  subtype. Likewise for a static predicate, with Assertion_Error.

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;
procedure Opt_Static_Range is
   type Color is (Red, Green, Blue);
   type Real is digits 6;
   type Small is range 1 .. 100;
   subtype Odd is Integer range 1 .. 9
     with Static_Predicate => Odd in 1 | 3 | 5 | 7 | 9;
   subtype Opt_Color is null or Color;
   subtype Warm is Opt_Color range Red .. Green;
   subtype Cool is null or Color range Green .. Blue;
   subtype Opt_Pos is null or Positive;
   subtype Opt_Small is null or Small;
   subtype Unit is null or Real range 0.0 .. 1.0;
   subtype Opt_Odd is null or Odd;

   Big : constant := 110;

   type Rec is record
      W : Warm;
      P : Opt_Pos;
   end record;
   type Vec is array (1 .. 2) of Warm;

   generic
      with procedure T;
   procedure Try (S : String);
   procedure Try (S : String) is
   begin
      T;
      Put_Line (S & ": none");
   exception
      when Constraint_Error => Put_Line (S & ": constraint");
      when Assertion_Error  => Put_Line (S & ": predicate");
   end Try;

   W : Warm;
   C : Cool;
   R : Rec;
   V : Vec;
   U : Unit;
   O : Opt_Odd;
   S : Opt_Small;
   N : null or Integer;
   B : Boolean := True;

   procedure Par (X : Warm) is null;
   procedure Def (X : Warm := Blue) is null;
   function Res return Warm is
   begin
      return Blue;
   end Res;
   function Expr return Opt_Pos is (0);

   procedure P1 is begin W := Blue; end P1;
   procedure P2 is X : Cool := Red; begin C := X; end P2;
   procedure P3 is begin R := (Blue, 1); end P3;
   procedure P4 is begin R := (Red, 0); end P4;
   procedure P5 is begin R.P := -1; end P5;
   procedure P6 is begin V := (Red, Blue); end P6;
   procedure P7 is begin V := (others => Blue); end P7;
   procedure P8 is begin Par (Blue); end P8;
   procedure P9 is begin Def; end P9;
   procedure Q1 is begin W := Res; end Q1;
   procedure Q2 is begin R.P := Expr; end Q2;
   procedure Q3 is begin U := 1.5; end Q3;
   procedure Q4 is begin S := Big; end Q4;
   procedure Q5 is begin S := 2 * 60; end Q5;
   procedure Q6 is begin W := (if B then Blue else Red); end Q6;
   procedure Q7 is begin W := Color'Val (2); end Q7;
   procedure Q8 is begin O := 4; end Q8;
   procedure Q9 is begin O := 11; end Q9;
   procedure R1 is
      type D is record
         F : Warm := Blue;
      end record;
      X : D;
   begin
      W := X.F;
   end R1;
   procedure R2 is begin N := Integer'(Opt_Pos'(-5)); end R2;
   procedure R3 is begin W := Green; O := 5; S := 100; U := 1.0; end R3;

   procedure T1 is new Try (P1);
   procedure T2 is new Try (P2);
   procedure T3 is new Try (P3);
   procedure T4 is new Try (P4);
   procedure T5 is new Try (P5);
   procedure T6 is new Try (P6);
   procedure T7 is new Try (P7);
   procedure T8 is new Try (P8);
   procedure T9 is new Try (P9);
   procedure U1 is new Try (Q1);
   procedure U2 is new Try (Q2);
   procedure U3 is new Try (Q3);
   procedure U4 is new Try (Q4);
   procedure U5 is new Try (Q5);
   procedure U6 is new Try (Q6);
   procedure U7 is new Try (Q7);
   procedure U8 is new Try (Q8);
   procedure U9 is new Try (Q9);
   procedure V1 is new Try (R1);
   procedure V2 is new Try (R2);
   procedure V3 is new Try (R3);
begin
   T1 ("assignment");
   T2 ("object");
   T3 ("aggregate 1");
   T4 ("aggregate 2");
   T5 ("component");
   T6 ("array aggregate");
   T7 ("others");
   T8 ("parameter");
   T9 ("default parameter");
   U1 ("return");
   U2 ("expression function");
   U3 ("real");
   U4 ("first subtype");
   U5 ("operator");
   U6 ("conditional");
   U7 ("attribute");
   U8 ("predicate");
   U9 ("range and predicate");
   V1 ("default component");
   V2 ("qualified");
   V3 ("in range");
end Opt_Static_Range;

--  TEST: run -gnatX0 -gnata -gnatws
--  OUTPUT: assignment: constraint
--  OUTPUT: object: constraint
--  OUTPUT: aggregate 1: constraint
--  OUTPUT: aggregate 2: constraint
--  OUTPUT: component: constraint
--  OUTPUT: array aggregate: constraint
--  OUTPUT: others: constraint
--  OUTPUT: parameter: constraint
--  OUTPUT: default parameter: constraint
--  OUTPUT: return: constraint
--  OUTPUT: expression function: constraint
--  OUTPUT: real: constraint
--  OUTPUT: first subtype: constraint
--  OUTPUT: operator: constraint
--  OUTPUT: conditional: constraint
--  OUTPUT: attribute: constraint
--  OUTPUT: predicate: predicate
--  OUTPUT: range and predicate: constraint
--  OUTPUT: default component: constraint
--  OUTPUT: qualified: constraint
--  OUTPUT: in range: none

--  TEST: run -gnatX0 -gnata -gnatws -O2
--  OUTPUT: assignment: constraint
--  OUTPUT: object: constraint
--  OUTPUT: aggregate 1: constraint
--  OUTPUT: aggregate 2: constraint
--  OUTPUT: component: constraint
--  OUTPUT: array aggregate: constraint
--  OUTPUT: others: constraint
--  OUTPUT: parameter: constraint
--  OUTPUT: default parameter: constraint
--  OUTPUT: return: constraint
--  OUTPUT: expression function: constraint
--  OUTPUT: real: constraint
--  OUTPUT: first subtype: constraint
--  OUTPUT: operator: constraint
--  OUTPUT: conditional: constraint
--  OUTPUT: attribute: constraint
--  OUTPUT: predicate: predicate
--  OUTPUT: range and predicate: constraint
--  OUTPUT: default component: constraint
--  OUTPUT: qualified: constraint
--  OUTPUT: in range: none

--  TEST: compile -gnatX0 -gnata
--  EXPECT: opt_static_range.adb:53:31: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:56:14: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:58:37: warning: value not in range of type "Standard.Positive"
--  EXPECT: opt_static_range.adb:60:31: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:61:32: warning: value not in range of subtype of "Color" defined at line 16
--  EXPECT: opt_static_range.adb:62:32: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:63:37: warning: value not in range of type "Standard.Positive"
--  EXPECT: opt_static_range.adb:64:33: warning: value not in range of type "Standard.Positive"
--  EXPECT: opt_static_range.adb:65:37: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:66:42: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:67:31: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:68:26: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:71:31: warning: value not in range of subtype of "Real" defined at line 19
--  EXPECT: opt_static_range.adb:72:31: warning: value not in range of type "Small" defined at line 11
--  EXPECT: opt_static_range.adb:73:33: warning: value not in range of type "Small" defined at line 11
--  EXPECT: opt_static_range.adb:74:42: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:75:36: warning: value not in range of subtype of "Color" defined at line 15
--  EXPECT: opt_static_range.adb:76:31: warning: static expression fails static predicate check on "Odd"
--  EXPECT: opt_static_range.adb:77:31: warning: value not in range of type "Odd" defined at line 12
--  EXPECT: opt_static_range.adb:80:22: warning: value not in range of subtype of "Color" defined at line 15
--  ERRORS: 0
