--  The value of a scalar optional is never static, even if the optional is a
--  qualified literal: a value out of range raises Constraint_Error at run
--  time (possibly with a warning), it is not an illegal static expression

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Static_Value is
   subtype Opt_Int is null or Integer;
   subtype Opt_Flt is null or Float;
   subtype Opt_Nat is null or Natural;

   generic
      Name : String;
      with procedure Call;
   procedure Try;

   procedure Try is
   begin
      Call;
      Put_Line (Name & ": none");
   exception
      when Constraint_Error => Put_Line (Name & ": CE");
   end Try;

   procedure Default (X : Natural := Natural (Opt_Int'(-1))) is
   begin
      if X = 1 then Put_Line ("?"); end if;
   end Default;

   I : Integer := 0;
   N : Opt_Nat;

   procedure P1 is begin I := Integer (Opt_Flt'(3.0E20)); end P1;
   procedure P2 is begin I := Natural (Opt_Int'(-1)); end P2;
   procedure P3 is begin Default; end P3;
   procedure P4 is begin N := Opt_Nat (Opt_Int'(-1)); end P4;
   procedure P5 is X : constant Natural := Opt_Int'(-1); begin I := X; end P5;
   procedure P6 is begin I := Integer (Opt_Flt'(2.5)); end P6;
   procedure P7 is begin I := Integer (Opt_Flt'(null)); end P7;

   procedure T1 is new Try ("float", P1);
   procedure T2 is new Try ("range", P2);
   procedure T3 is new Try ("default", P3);
   procedure T4 is new Try ("optional", P4);
   procedure T5 is new Try ("implicit", P5);
   procedure T6 is new Try ("valid", P6);
   procedure T7 is new Try ("null", P7);
begin
   T1; T2; T3; T4; T5;

   if I /= 0 or N /= null then
      Put_Line ("BAD");
   end if;

   T6;

   if I /= 3 then
      Put_Line ("BAD");
   end if;

   T7;
end Opt_Static_Value;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: float: CE
--  OUTPUT: range: CE
--  OUTPUT: default: CE
--  OUTPUT: optional: CE
--  OUTPUT: implicit: CE
--  OUTPUT: valid: none
--  OUTPUT: null: CE

--  TEST: run -gnatX0 -gnatws -O2 -gnatn
--  OUTPUT: float: CE
--  OUTPUT: range: CE
--  OUTPUT: default: CE
--  OUTPUT: optional: CE
--  OUTPUT: implicit: CE
--  OUTPUT: valid: none
--  OUTPUT: null: CE

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata
--  OUTPUT: float: CE
--  OUTPUT: range: CE
--  OUTPUT: default: CE
--  OUTPUT: optional: CE
--  OUTPUT: implicit: CE
--  OUTPUT: valid: none
--  OUTPUT: null: CE
