--  Volatile scalar optionals as actuals of entry calls in the select statements,
--  with and without a call accepted (see opt_scalar_volatile_actual.adb). The
--  triggering statements and entry calls have no statements after them.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Volatile_Select is
   subtype On is null or Natural; subtype Oi is null or Integer;
   type Rec is record V : On with Volatile; end record;
   package Ip is type I1 is limited interface; procedure E (S : in out I1; X : in out Integer) is abstract; procedure O (S : in out I1; X : in out Oi) is abstract; end Ip; use Ip;
   Open : Boolean := True; Bad : Boolean := False;
   protected type Pt is new I1 with overriding entry E (X : in out Integer); overriding entry O (X : in out Oi); end Pt;
   protected body Pt is
      entry E (X : in out Integer) when Open is begin X := (if Bad then -1 else X + 1); end E;
      entry O (X : in out Oi) when Open is begin X := (if Bad then -1 else Integer (X) + 1); end O; end Pt;
   P : aliased Pt; I : access I1'Class := P'Unchecked_Access;
   V : On; R : null or Rec; Rn : Rec; A : array (1 .. 2) of On with Volatile_Components;
   W : Duration; J : Integer;
   procedure S7 is begin select I.E (V); then abort delay W; end select; end S7;
   procedure S8 is begin select I.O (Rn.V); then abort delay W; end select; end S8;
   procedure S9 is begin select I.E (A (J)); then abort delay W; end select; end S9;
begin
   for B in Boolean loop Bad := B; for O in Boolean loop Open := O; W := (if O then 20.0 else 0.01);
   for K in 1 .. 12 loop
      V := 5; R := Rec'(V => 5); Rn.V := 5; A := (5, 5); J := 2;
      declare Ce : Boolean := False; T : Integer; begin
         begin case K is
            when 1 => select P.E (V); else null; end select;
            when 2 => select P.E (A (J)); or delay W; end select;
            when 3 => declare begin P.E (Integer (V)); exception when Program_Error => null; end;
            when 4 => select P.E (V); then abort delay W; end select;
            when 5 => select P.O (R.V); or delay W; end select;
            when 6 => select P.O (A (J)); then abort delay W; end select;
            when 7 => S7; when 8 => S8; when 9 => S9;
            when 10 => select I.E (V); else null; end select;
            when 11 => select I.O (R.V); or delay W; end select;
            when others => select I.E (Integer (A (J))); or delay W; end select;
         end case; exception when Constraint_Error => Ce := True; end;
         T := (case K is when 1 | 3 | 4 | 7 | 10 => Integer'(V), when 5 | 11 => Integer'(R.V), when 8 => Integer'(Rn.V), when others => Integer'(A (2)));
         if T /= (if O and not B then 6 else 5) or else Ce /= (O and B) then Put_Line ("wrong" & K'Image & O'Image & B'Image & T'Image & Ce'Image); end if;
         R := null;
      end;
      exit when not O and K = 2;
   end loop;
   if not O then for K in 4 .. 12 loop V := 5; R := Rec'(V => 5); Rn.V := 5; A := (5, 5); J := 2;
      case K is when 4 => select P.E (V); then abort delay W; end select; when 5 => select P.O (R.V); or delay W; end select; when 7 => S7; when 8 => S8; when 9 => S9;
         when 10 => select I.E (V); else null; end select; when others => select I.E (Integer (A (J))); or delay W; end select; end case;
      if Integer'(V) /= 5 or Integer'(R.V) /= 5 or Integer'(Rn.V) /= 5 or Integer'(A (2)) /= 5 then Put_Line ("wrong closed" & K'Image); end if; end loop; end if;
   end loop; end loop; Put_Line ("done");
end Opt_Scalar_Volatile_Select;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -O2 -gnatn
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata
--  OUTPUT: done
