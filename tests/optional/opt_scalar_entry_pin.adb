--  Entry calls with actuals that are parts of optional objects and need a
--  copy: the objects are not in use any more after the call has been aborted
--  or cancelled, or has raised Tasking_Error

with Ada.Text_IO; use Ada.Text_IO; with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Scalar_Entry_Pin is
   -- abort of the caller while queued with a pin; pin must be released
   subtype On is null or Natural; subtype Oi is null or Integer;
   type Rec is record A : On; end record;
   type Oa is array (Positive range <>) of On;
   R : null or Rec := Rec'(A => 1); S : null or Oa := Oa'(1, 2, 3); J : Integer := 1;
   protected P is entry Never (X : in out Oi); entry Fam (1 .. 3) (X : in out Oi; Y : out Oi); end P;
   protected body P is entry Never (X : in out Oi) when False is begin X := 1; end Never; 
      entry Fam (for K in 1 .. 3) (X : in out Oi; Y : out Oi) when True is begin X := 5; J := 3; Y := 6; end Fam; end P;
   task T is entry Never (X : in out Oi); entry Go; end T;
   task body T is begin accept Go; end T;
begin
   for K in 1 .. 2 loop
      declare
         task C; task body C is begin if K = 1 then P.Never (R.A); else P.Never (S (J)); end if; end C;
      begin
         delay 0.02; abort C;
         delay 0.02;
      end;
      R := Rec'(A => 2); S := Oa'(4, 5, 6);
      Put_Line ("released");
   end loop;
   select P.Never (R.A); or delay 0.01; end select; R := null; S := null; Put_Line ("released");
   R := Rec'(A => 2); S := Oa'(4, 5, 6);
   P.Fam (J) (S (J), R.A);
   Put_Line (Boolean'Image (S (1) = 5 and then S (3) = 6 and then R.A = 6));
   J := 1; P.Fam (J) (X => S (J), Y => S (J + 1));
   Put_Line (Boolean'Image (S (1) = 5 and then S (2) = 6));
   J := 4;
   begin P.Fam (1) (S (J), R.A); exception when Constraint_Error => Put_Line ("index checked before" & J'Image); end;
   T.Go; delay 0.01;
   begin J := 1; T.Never (S (J)); exception when Tasking_Error => Put_Line ("TE"); end;
   S := null; R := null; Put_Line ("released");
exception when E : others => Put_Line (Exception_Information (E));
end Opt_Scalar_Entry_Pin;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: released
--  OUTPUT: released
--  OUTPUT: released
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: index checked before 4
--  OUTPUT: TE
--  OUTPUT: released

--  TEST: run -gnatX0 -gnatws -O2 -gnatn
--  OUTPUT: released
--  OUTPUT: released
--  OUTPUT: released
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: index checked before 4
--  OUTPUT: TE
--  OUTPUT: released

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata
--  OUTPUT: released
--  OUTPUT: released
--  OUTPUT: released
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: index checked before 4
--  OUTPUT: TE
--  OUTPUT: released
