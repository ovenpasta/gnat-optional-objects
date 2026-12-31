--  null or S, S with a predicate: checked if the value is not null, only if
--  predicates are enabled, in the order of an object of S (range first).
--  (the compiler does not take the assertion policy of Even into account for
--  its constrained subtype Small_Even, for an object of S either)

with Ada.Assertions; use Ada.Assertions;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Text_IO;    use Ada.Text_IO;
procedure Opt_Scalar_Sub_Pred is
   Calls : Natural := 0;

   function Even_Test (X : Integer) return Boolean is
   begin
      Calls := Calls + 1;
      return X mod 2 = 0;
   end Even_Test;

   subtype Even is Integer with Dynamic_Predicate => Even_Test (Even);
   subtype Odd is Integer range 1 .. 9
     with Static_Predicate => Odd in 1 | 3 | 5 | 7 | 9;
   Failed : exception;
   subtype Msg is Integer
     with Dynamic_Predicate => Msg > 10,
          Predicate_Failure => raise Failed with "small" & Msg'Image;
   subtype Small_Even is Even range 0 .. 10;

   function Id (X : Integer) return Integer is (X);
   Two   : null or Integer := Id (2);
   Three : null or Integer := Id (3);
   Many  : null or Integer := Id (12);
   Nul   : null or Integer;

   type Rec is record
      E : null or Even;
      O : null or Odd := 3;
   end record;

   generic
      with procedure Run;
   procedure Try (Name : String);

   procedure Try (Name : String) is
   begin
      Run;
      Put_Line (Name & ": none");
   exception
      when Constraint_Error => Put_Line (Name & ": constraint");
      when Assertion_Error  => Put_Line (Name & ": predicate");
      when X : Failed       =>
         Put_Line (Name & ": " & Exception_Message (X));
   end Try;

   E : null or Even;
   O : null or Odd;
   M : null or Msg;
   S : null or Small_Even;
   R : Rec;

   procedure P1 is begin E := Two; end P1;
   procedure P2 is begin E := Three; end P2;
   procedure P3 is begin E := Nul; end P3;
   procedure P4 is begin O := Three; O := null; end P4;
   procedure P5 is begin O := Two; end P5;
   procedure P6 is begin O := Many; end P6;
   procedure P7 is begin M := Two; end P7;
   procedure P8 is begin S := Many; end P8;
   procedure P9 is begin S := Three; end P9;
   procedure P10 is begin S := E; end P10;
   procedure P11 is begin R := (E => Three, O => Nul); end P11;
   procedure P12 is begin R := (E => Two, O => Three); end P12;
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
begin
   T1 ("even 2");
   T2 ("even 3");
   if E /= 2 then
      Put_Line ("(E changed)");
   end if;
   Calls := 0;
   T3 ("even null");
   if Calls /= 0 then
      Put_Line ("predicate called for null");
   end if;
   T4 ("odd 3");
   T5 ("odd 2");
   T6 ("odd 12");
   T7 ("msg 2");
   T8 ("small 12");
   T9 ("small 3");
   T10 ("small null");
   T11 ("rec 3");
   T12 ("rec 2");
end Opt_Scalar_Sub_Pred;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: even 2: none
--  OUTPUT: even 3: predicate
--  OUTPUT: even null: none
--  OUTPUT: odd 3: none
--  OUTPUT: odd 2: predicate
--  OUTPUT: odd 12: constraint
--  OUTPUT: msg 2: small 2
--  OUTPUT: small 12: constraint
--  OUTPUT: small 3: predicate
--  OUTPUT: small null: none
--  OUTPUT: rec 3: predicate
--  OUTPUT: rec 2: none

--  TEST: run -gnatX0 -O2
--  OUTPUT: even 2: none
--  OUTPUT: even 3: none
--  OUTPUT: (E changed)
--  OUTPUT: even null: none
--  OUTPUT: odd 3: none
--  OUTPUT: odd 2: none
--  OUTPUT: odd 12: constraint
--  OUTPUT: msg 2: none
--  OUTPUT: small 12: constraint
--  OUTPUT: small 3: predicate
--  OUTPUT: small null: none
--  OUTPUT: rec 3: none
--  OUTPUT: rec 2: none

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: even 2: none
--  OUTPUT: even 3: predicate
--  OUTPUT: even null: none
--  OUTPUT: odd 3: none
--  OUTPUT: odd 2: predicate
--  OUTPUT: odd 12: constraint
--  OUTPUT: msg 2: small 2
--  OUTPUT: small 12: constraint
--  OUTPUT: small 3: predicate
--  OUTPUT: small null: none
--  OUTPUT: rec 3: predicate
--  OUTPUT: rec 2: none

--  TEST: run -gnatX0 -gnatVa -gnata
--  OUTPUT: even 2: none
--  OUTPUT: even 3: predicate
--  OUTPUT: even null: none
--  OUTPUT: odd 3: none
--  OUTPUT: odd 2: predicate
--  OUTPUT: odd 12: constraint
--  OUTPUT: msg 2: small 2
--  OUTPUT: small 12: constraint
--  OUTPUT: small 3: predicate
--  OUTPUT: small null: none
--  OUTPUT: rec 3: predicate
--  OUTPUT: rec 2: none
