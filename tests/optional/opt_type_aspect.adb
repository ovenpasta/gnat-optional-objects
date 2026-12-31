--  "type T is null or <definition>" with the aspects, pragmas and clauses that
--  concern its values: predicates (checked if the value is not null, together
--  with those of a subtype), Default_Value (only for not null T), Small,
--  Machine_Radix and enumeration representation clauses.

with Ada.Assertions; use Ada.Assertions;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO;    use Ada.Text_IO;
procedure Opt_Type_Aspect is
   Calls : Natural := 0;

   package P is
      --  Ok and Dflt are declared later

      type T is null or range 0 .. 100
        with Dynamic_Predicate => Ok (Integer (T)) and then T mod 2 = 0,
             Default_Value     => Dflt;
      Dflt : constant := 8;
      function Ok (X : Integer) return Boolean;

      type S is null or range 0 .. 10
        with Static_Predicate => S in 1 | 3 | 5, Default_Value => 3;

      type E is null or (A, B, C, D)
        with Predicate         => E /= B,
             Predicate_Failure => "bad E",
             Default_Value     => C;
      for E use (A => 2, B => 4, C => 9, D => 20);

      type F is null or delta 0.1 range 0.0 .. 10.0 with Small => 0.1;
      type G is null or delta 0.1 range 0.0 .. 10.0;
      for G'Small use 0.05;
      type H is null or delta 0.01 digits 5 with Machine_Radix => 10;
      type I is null or delta 0.01 digits 5;
      for I'Machine_Radix use 10;

      type J is null or mod 256;
      pragma Predicate (J, J /= 7 and then P.J /= 9);
      pragma Predicate_Failure (J, "J is" & J'Image);

      type Fl is null or digits 6
        with Predicate => Fl < 10.0, Default_Value => 1.5;

      subtype Sub is T range 0 .. 50 with Dynamic_Predicate => Sub /= 4;

      type Rec is record
         X : T;
         Y : not null T;
         Z : S;
         W : not null S;
         V : not null E;
      end record;
   end P;

   package body P is
      function Ok (X : Integer) return Boolean is
      begin
         Calls := Calls + 1;
         return X /= 6;
      end Ok;
   end P;
   use P;

   function Id (X : Integer) return Integer is (X);

   generic
      with procedure Run;
   procedure Try (Name : String);

   procedure Try (Name : String) is
   begin
      Run;
      Put_Line (Name & ": none");
   exception
      when Constraint_Error    => Put_Line (Name & ": constraint");
      when X : Assertion_Error =>
         Put_Line
           (Name & ": predicate"
            & (if Exception_Message (X)'Length < 9
               then ", " & Exception_Message (X) else ""));
   end Try;

   X  : T;
   Y  : not null T;
   Z  : S;
   Zn : not null S;
   K  : E;
   Kn : not null E;
   R  : Fl;
   Rn : not null Fl;
   U  : Sub;
   Q  : Rec;
   M  : J;

   procedure P1 is begin X := T (Id (3)); end P1;
   procedure P2 is begin X := T (Id (6)); end P2;
   procedure P3 is begin X := T (Id (4)); end P3;
   procedure P4 is begin U := X; end P4;
   procedure P5 is begin X := null; U := X; Q.X := null; end P5;
   procedure P6 is begin Z := S (Id (2)); end P6;
   procedure P7 is begin Y := T (Id (5)); end P7;
   procedure P8 is begin M := J (Id (7)); end P8;
   procedure P9 is begin M := J (Id (9)); end P9;
   procedure P10 is begin R := Fl (Id (11)); end P10;
   procedure P11 is begin Q.X := T (Id (3)); end P11;
   procedure P12 is begin U := Sub (Id (60)); end P12;
   procedure P13 is begin U := Sub (Id (3)); end P13;
   procedure P14 is begin X := T'Value (" 5"); end P14;
   procedure P15 is begin K := E'Val (Id (1)); end P15;
   procedure T1 is new Try (P1);
   procedure T2 is new Try (P2);
   procedure T3 is new Try (P3);
   procedure T4 is new Try (P4);
   procedure T5 is new Try (P5);
   procedure T6 is new Try (P6);
   procedure T7 is new Try (P7);
   procedure T8 is new Try (P8);
   procedure T9 is new Try (P9);
   procedure T10 is new Try (P10);
   procedure T11 is new Try (P11);
   procedure T12 is new Try (P12);
   procedure T13 is new Try (P13);
   procedure T14 is new Try (P14);
   procedure T15 is new Try (P15);
begin
   Put_Line (Boolean'(X = null and Z = null and K = null and R = null)'Image);
   Put_Line (Boolean'(Q.X = null and Q.Z = null)'Image);
   Put_Line (Y'Image & Zn'Image & " " & Kn'Image & Q.Y'Image & Q.W'Image
             & " " & Q.V'Image & Boolean'(Rn = 1.5)'Image);
   Put_Line (E'Enum_Rep (Kn)'Image & E'Pos (D)'Image
             & Integer'(E'Enum_Rep (D))'Image);
   Put_Line (Boolean'(F'Small = 0.1)'Image & Boolean'(G'Small = 0.05)'Image
             & H'Machine_Radix'Image & I'Machine_Radix'Image);
   Put_Line (S'First_Valid'Image & S'Last_Valid'Image);
   T1 ("odd");
   T2 ("6");
   T3 ("4");
   T4 ("4 for Sub");
   Calls := 0;
   T5 ("null");
   Put_Line (Calls'Image);
   T6 ("static");
   T7 ("not null");
   T8 ("pragma 7");
   T9 ("pragma 9");
   T10 ("float");
   T11 ("component");
   T12 ("range");
   T13 ("Sub, predicate of T");
   T14 ("Value");
   T15 ("enumeration");
end Opt_Type_Aspect;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  8 3 C 8 3 CTRUE
--  OUTPUT:  9 3 20
--  OUTPUT: TRUETRUE 10 10
--  OUTPUT:  1 5
--  OUTPUT: odd: predicate
--  OUTPUT: 6: predicate
--  OUTPUT: 4: none
--  OUTPUT: 4 for Sub: predicate
--  OUTPUT: null: none
--  OUTPUT:  0
--  OUTPUT: static: predicate
--  OUTPUT: not null: predicate
--  OUTPUT: pragma 7: predicate, J is 7
--  OUTPUT: pragma 9: predicate, J is 9
--  OUTPUT: float: predicate
--  OUTPUT: component: predicate
--  OUTPUT: range: constraint
--  OUTPUT: Sub, predicate of T: predicate
--  OUTPUT: Value: predicate
--  OUTPUT: enumeration: predicate, bad E

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  8 3 C 8 3 CTRUE
--  OUTPUT:  9 3 20
--  OUTPUT: TRUETRUE 10 10
--  OUTPUT:  1 5
--  OUTPUT: odd: predicate
--  OUTPUT: 6: predicate
--  OUTPUT: 4: none
--  OUTPUT: 4 for Sub: predicate
--  OUTPUT: null: none
--  OUTPUT:  0
--  OUTPUT: static: predicate
--  OUTPUT: not null: predicate
--  OUTPUT: pragma 7: predicate, J is 7
--  OUTPUT: pragma 9: predicate, J is 9
--  OUTPUT: float: predicate
--  OUTPUT: component: predicate
--  OUTPUT: range: constraint
--  OUTPUT: Sub, predicate of T: predicate
--  OUTPUT: Value: predicate
--  OUTPUT: enumeration: predicate, bad E

--  TEST: run -gnatX0 -gnata -gnatVa
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  8 3 C 8 3 CTRUE
--  OUTPUT:  9 3 20
--  OUTPUT: TRUETRUE 10 10
--  OUTPUT:  1 5
--  OUTPUT: odd: predicate
--  OUTPUT: 6: predicate
--  OUTPUT: 4: none
--  OUTPUT: 4 for Sub: predicate
--  OUTPUT: null: none
--  OUTPUT:  0
--  OUTPUT: static: predicate
--  OUTPUT: not null: predicate
--  OUTPUT: pragma 7: predicate, J is 7
--  OUTPUT: pragma 9: predicate, J is 9
--  OUTPUT: float: predicate
--  OUTPUT: component: predicate
--  OUTPUT: range: constraint
--  OUTPUT: Sub, predicate of T: predicate
--  OUTPUT: Value: predicate
--  OUTPUT: enumeration: predicate, bad E

--  TEST: run -gnatX0
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  8 3 C 8 3 CTRUE
--  OUTPUT:  9 3 20
--  OUTPUT: TRUETRUE 10 10
--  OUTPUT:  1 5
--  OUTPUT: odd: none
--  OUTPUT: 6: none
--  OUTPUT: 4: none
--  OUTPUT: 4 for Sub: none
--  OUTPUT: null: none
--  OUTPUT:  0
--  OUTPUT: static: none
--  OUTPUT: not null: none
--  OUTPUT: pragma 7: none
--  OUTPUT: pragma 9: none
--  OUTPUT: float: none
--  OUTPUT: component: none
--  OUTPUT: range: constraint
--  OUTPUT: Sub, predicate of T: predicate
--  OUTPUT: Value: none
--  OUTPUT: enumeration: none
