--  Actuals of mode in out and out that need a copy, in all the forms of entry
--  calls. The name is evaluated once, before the call: the copy back goes to
--  the object that it denoted then, also if the body changes the index, sets
--  the access value to null, or tries to replace the enclosing optional
--  object, which is in use. There is no copy back if the call is not accepted
--  or raises an exception.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Entry_Actual is
   subtype On is null or Natural; subtype Oi is null or Integer;
   type Arr is array (1 .. 3) of On;
   type Rec is record A : On; end record;
   type Acc is access Arr;
   function Id (X : Integer) return Integer is (X);
   A : Arr; J : Integer; Q, Q0 : Acc; R : null or Rec; V : On; Evals : Natural := 0;
   Closed : Boolean := False;
   --  Mode of the callee: 0 change names, 1 replace R, 2 raise, 3 bad value
   M : Integer := 0;
   procedure Work (X : in out Oi; Out_Mode : Boolean := False) is
   begin
      X := 7; J := 9; Q := null;
      case M is
         when 1 => R := Rec'(A => 55);
         when 2 => raise Tasking_Error;
         when 3 => X := Id (-1);
         when 4 => R := null;
         when others => null;
      end case;
   end Work;
   function Ix return Integer is begin Evals := Evals + 1; return J; end Ix;
   package Ip is
   type I1 is limited interface;
   procedure Ent (S : in out I1; X : in out Oi) is abstract;
   procedure Eou (S : in out I1; X : out Oi) is abstract;
   end Ip;
   use Ip;
   type I2 is synchronized interface and I1;
   protected type Pt is new I2 with
      overriding entry Ent (X : in out Oi);
      overriding entry Eou (X : out Oi);
      entry Fam (1 .. 3) (X : in out Oi);
      entry Never (X : in out Oi);
      entry Rq (X : in out Oi);
      procedure Pro (X : in out Oi);
   end Pt;
   protected body Pt is
      entry Ent (X : in out Oi) when not Closed is begin Work (X); end Ent;
      entry Eou (X : out Oi) when not Closed is begin X := 1; Work (X); end Eou;
      entry Fam (for K in 1 .. 3) (X : in out Oi) when True is begin Work (X); if M = 0 then X := 10 + K; end if; end Fam;
      entry Never (X : in out Oi) when False is begin X := 99; end Never;
      entry Rq (X : in out Oi) when True is begin X := 3; requeue Ent; end Rq;
      procedure Pro (X : in out Oi) is begin Work (X); end Pro;
   end Pt;
   protected Single is entry E (X : in out Oi); end Single;
   protected body Single is entry E (X : in out Oi) when True is begin Work (X); end E; end Single;
   task type Tt is new I2 with
      entry Ent (X : in out Oi); entry Eou (X : out Oi); entry Fam (1 .. 3) (X : in out Oi); entry Rq (X : in out Oi); entry Never (X : in out Oi);
   end Tt;
   task body Tt is
   begin
      loop
         begin
            select accept Ent (X : in out Oi) do Work (X); end Ent;
            or accept Eou (X : out Oi) do X := 1; Work (X); end Eou;
            or accept Fam (2) (X : in out Oi) do Work (X); if M = 0 then X := 12; end if; end Fam;
            or accept Rq (X : in out Oi) do X := 3; requeue Ent; end Rq;
            or terminate; end select;
         exception when others => null; end;
      end loop;
   end Tt;
   P : Pt; T : Tt;
   Tp : access I1'Class; Tq : access I1'Class;
   Po : aliased Pt; To : aliased Tt;
   Two : Integer := 2;
   Refused : Boolean;
   Wait : Duration;
   type Outcome is (None, Constraint, Program, Tasking);
   Raised, Expected : Outcome;
   Value : Integer;
   procedure Abp is begin select Tp.Ent (Q (Ix)); then abort delay Wait; Refused := True; end select; end Abp;
   procedure Abq is begin select Tq.Ent (A (Ix)); then abort delay Wait; Refused := True; end select; end Abq;
begin
   Tp := Po'Unchecked_Access; Tq := To'Unchecked_Access;
   for Md in 0 .. 4 loop
   for C in Boolean loop
   for K in 1 .. 26 loop
      Refused := False; Raised := None;
      Wait := (if C or else K = 26 then 0.01 else 20.0);
      M := Md; Closed := C; J := Id (1); A := (1, 2, 3); Q := new Arr'(1, 2, 3); Q0 := Q; R := Rec'(A => 1); V := 1; Evals := 0;
      --  (Without optional objects, GNAT does not propagate the exception of
      --  the entry in forms 24 and 25.)

      if Md = 2 and then K in 24 | 25 then goto Skip; end if;
      if C and then (Md /= 0 or else K in 1 .. 10 | 20 .. 23) then goto Skip; end if;
      begin
         case K is
            when 1 => P.Ent (A (Ix)); when 2 => P.Eou (Q (Ix)); when 3 => P.Ent (R.A);
            when 4 => T.Ent (A (Ix)); when 5 => T.Eou (Q (Ix)); when 6 => T.Ent (R.A);
            when 7 => P.Fam (Two) (A (Ix)); when 8 => T.Fam (Two) (Q (Ix)); 
            when 9 => P.Rq (A (Ix)); when 10 => T.Rq (R.A);
            when 11 => select P.Ent (A (Ix)); or delay Wait; Refused := True; end select;
            when 12 => select T.Eou (Q (Ix)); or delay Wait; Refused := True; end select;
            when 13 => select P.Ent (R.A); else Refused := True; end select;
            when 14 => select P.Eou (Q (Ix)); else Refused := True; end select;
            when 15 => select P.Ent (A (Ix)); then abort delay Wait; Refused := True; end select;
            when 16 => select T.Eou (Q (Ix)); then abort delay Wait; Refused := True; end select;
            when 17 => select Tp.Ent (A (Ix)); or delay Wait; Refused := True; end select;
            when 18 => select Tq.Eou (Q (Ix)); or delay Wait; Refused := True; end select;
            when 19 => select Tp.Eou (R.A); else Refused := True; end select;
            when 20 => Tp.Ent (A (Ix)); when 21 => Tq.Eou (Q (Ix)); when 22 => Tq.Ent (R.A);
            when 23 => Single.E (Q (Ix));
            when 24 => Abp;
            when 25 => Abq;
            when others => select P.Never (R.A); or delay Wait; Refused := True; end select;
         end case;
      exception
         when Constraint_Error => Raised := Constraint;
         when Program_Error => Raised := Program;
         when Tasking_Error => Raised := Tasking;
      end;

      --  The object denoted before the call has the new value, unless the
      --  call was not accepted or has raised an exception

      Expected :=
        (if K = 26 then None
         elsif M in 1 | 4 and then K in 3 | 6 | 10 | 13 | 19 | 22
         then Program
         elsif M = 2 then Tasking
         elsif M = 3 then Constraint
         else None);
      Value :=
        (if Expected /= None or else K = 26
           or else (C and then K in 11 | 13 .. 15 | 17 | 19 | 24)
         then 1
         elsif M = 0 and then K in 7 | 8 then 12
         else 7);

      if Raised /= Expected
        or else Refused /= (K = 26 or else (C and then Value = 1))
        or else Evals /=
                  (if K in 3 | 6 | 10 | 13 | 19 | 22 | 26 then 0 else 1)
        or else A /= (if K in 1 | 4 | 7 | 9 | 11 | 15 | 17 | 20 | 25
                      then (Value, 2, 3) else (1, 2, 3))
        or else Q0.all /=
                  (if K in 2 | 5 | 8 | 12 | 14 | 16 | 18 | 21 | 23 | 24
                   then (Value, 2, 3) else (1, 2, 3))
        or else (K in 3 | 6 | 10 | 13 | 19 | 22 and then R.A /= Value)
      then
         Put_Line ("wrong: mode" & M'Image & " form" & K'Image & " "
                   & C'Image & " " & Raised'Image);
      end if;

      R := null;  --  not in use any more
      <<Skip>> null;
   end loop; end loop; end loop;
   Put_Line ("done");
end Opt_Scalar_Entry_Actual;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -O2 -gnatn
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata
--  OUTPUT: done
