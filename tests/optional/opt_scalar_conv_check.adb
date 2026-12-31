--  The checks of conversions between optional scalars, and to scalars: also
--  for components, renamings, a change of representation, a type derived from
--  the optional, and values known at compile time (these raise an exception,
--  with a warning)

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Scalar_Conv_Check is
   type Col is (Red, Green, Blue, White);
   type Rep is new Col;
   for Rep use (3, 5, 100, 200);
   subtype Mid is Rep range Green .. Blue;
   type Fx is delta 0.25 range -20.0 .. 20.0;
   type M is mod 16;
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;
   subtype Odd is Integer with Static_Predicate => Odd in 1 | 3 | 5;

   subtype Opt_Int is null or Integer;
   subtype Opt_Nat is null or Natural;
   subtype Opt_Lng is null or Long_Integer;
   subtype Opt_Flt is null or Float;
   subtype Opt_Fx  is null or Fx;
   subtype Opt_M   is null or M;
   subtype Opt_Col is null or Col;
   subtype Opt_Mid is null or Mid;
   subtype Opt_Evn is null or Even;
   subtype Opt_Odd is null or Odd;
   type Der is new Opt_Int;

   generic
      Name : String;
      with procedure Call;
   procedure Try;

   procedure Try is
   begin
      Call;
      Put_Line (Name & ": none");
   exception
      when E : others =>
         Put_Line
           (Name & ": " & (if Exception_Name (E) = "CONSTRAINT_ERROR"
                           then "CE" else "AE"));
   end Try;

   X  : Opt_Int := -3;
   L  : Opt_Lng := 2 ** 40;
   F  : Opt_Flt := 1.0E20;
   Q  : Opt_Fx := 1.0;
   Q1 : Fx := 1.0;
   C  : Opt_Col := Red;
   N  : Opt_Int;
   D  : Der := Der (X);

   Yi : Opt_Int;
   Yn : Opt_Nat;
   Ym : Opt_M;
   Yc : Opt_Mid;
   Ye : Opt_Evn;
   Yo : Opt_Odd;
   I  : Integer;

   type Rec is record
      A : Opt_Evn := Opt_Evn (Q);
   end record;

   procedure P01 is begin Yn := Opt_Nat (X); end P01;
   procedure P02 is begin Yn := Opt_Nat (L); end P02;
   procedure P03 is begin Yi := Opt_Int (L); end P03;
   procedure P04 is begin Yi := Opt_Int (F); end P04;
   procedure P05 is begin Ym := Opt_M (X); end P05;
   procedure P06 is begin Yc := Opt_Mid (C); end P06;
   procedure P07 is begin Yc := Opt_Mid (Col'(Red)); end P07;
   procedure P08 is begin Ye := Opt_Evn (Q); end P08;
   procedure P09 is begin Ye := Opt_Evn (Q1); end P09;
   procedure P10 is begin Yo := Opt_Odd (F); end P10;
   procedure P11 is begin I := Integer (N); end P11;
   procedure P12 is begin F := 1.0; I := Integer (Opt_Flt (N)); end P12;
   procedure P13 is begin Yn := Opt_Nat (D); end P13;
   procedure P14 is begin Yn := Opt_Nat (-1); end P14;
   procedure P15 is begin Ym := Opt_M (17); end P15;
   procedure P16 is R : Rec; begin Yi := Opt_Int (R.A); end P16;
   procedure P17 is
      R : Opt_Nat renames Opt_Nat (X);
   begin
      if R = 1 then Put_Line ("?"); end if;
   end P17;
   procedure P18 is
      R : Opt_Evn renames Opt_Evn (Q);
   begin
      if R = 1 then Put_Line ("?"); end if;
   end P18;
   procedure P19 is
      R : Opt_Nat renames Opt_Nat (N);
      S : Opt_Mid renames Opt_Mid (if Q = 1.0 then Col'(Green) else Col'(Red));
   begin
      if R /= null or S /= Green then Put_Line ("?"); end if;
   end P19;

   procedure T01 is new Try ("range", P01);
   procedure T02 is new Try ("base range", P02);
   procedure T03 is new Try ("overflow", P03);
   procedure T04 is new Try ("float overflow", P04);
   procedure T05 is new Try ("modular", P05);
   procedure T06 is new Try ("representation", P06);
   procedure T07 is new Try ("representation, scalar", P07);
   procedure T08 is new Try ("predicate, fixed", P08);
   procedure T09 is new Try ("predicate, fixed scalar", P09);
   procedure T10 is new Try ("static predicate", P10);
   procedure T11 is new Try ("null", P11);
   procedure T12 is new Try ("nested null", P12);
   procedure T13 is new Try ("derived", P13);
   procedure T14 is new Try ("literal", P14);
   procedure T15 is new Try ("modular literal", P15);
   procedure T16 is new Try ("component", P16);
   procedure T17 is new Try ("renaming", P17);
   procedure T18 is new Try ("renaming, predicate", P18);
   procedure T19 is new Try ("renaming, valid", P19);
begin
   T01; T02; T03; T04; T05; T06; T07; T08; T09; T10;
   T11; T12; T13; T14; T15; T16; T17; T18; T19;

   --  No target was changed

   if Yi /= null or Yn /= null or Ym /= null or Yc /= null or Ye /= null
     or Yo /= null
   then
      Put_Line ("BAD");
   end if;
end Opt_Scalar_Conv_Check;

--  TEST: run -gnatX0 -gnatws -gnata
--  OUTPUT: range: CE
--  OUTPUT: base range: CE
--  OUTPUT: overflow: CE
--  OUTPUT: float overflow: CE
--  OUTPUT: modular: CE
--  OUTPUT: representation: CE
--  OUTPUT: representation, scalar: CE
--  OUTPUT: predicate, fixed: AE
--  OUTPUT: predicate, fixed scalar: AE
--  OUTPUT: static predicate: CE
--  OUTPUT: null: CE
--  OUTPUT: nested null: CE
--  OUTPUT: derived: CE
--  OUTPUT: literal: CE
--  OUTPUT: modular literal: CE
--  OUTPUT: component: AE
--  OUTPUT: renaming: CE
--  OUTPUT: renaming, predicate: AE
--  OUTPUT: renaming, valid: none

--  TEST: run -gnatX0 -gnatws -gnata -O2 -gnatn
--  OUTPUT: range: CE
--  OUTPUT: base range: CE
--  OUTPUT: overflow: CE
--  OUTPUT: float overflow: CE
--  OUTPUT: modular: CE
--  OUTPUT: representation: CE
--  OUTPUT: representation, scalar: CE
--  OUTPUT: predicate, fixed: AE
--  OUTPUT: predicate, fixed scalar: AE
--  OUTPUT: static predicate: CE
--  OUTPUT: null: CE
--  OUTPUT: nested null: CE
--  OUTPUT: derived: CE
--  OUTPUT: literal: CE
--  OUTPUT: modular literal: CE
--  OUTPUT: component: AE
--  OUTPUT: renaming: CE
--  OUTPUT: renaming, predicate: AE
--  OUTPUT: renaming, valid: none

--  TEST: run -gnatX0 -gnatws -gnata -O2 -gnatN
--  OUTPUT: range: CE
--  OUTPUT: base range: CE
--  OUTPUT: overflow: CE
--  OUTPUT: float overflow: CE
--  OUTPUT: modular: CE
--  OUTPUT: representation: CE
--  OUTPUT: representation, scalar: CE
--  OUTPUT: predicate, fixed: AE
--  OUTPUT: predicate, fixed scalar: AE
--  OUTPUT: static predicate: CE
--  OUTPUT: null: CE
--  OUTPUT: nested null: CE
--  OUTPUT: derived: CE
--  OUTPUT: literal: CE
--  OUTPUT: modular literal: CE
--  OUTPUT: component: AE
--  OUTPUT: renaming: CE
--  OUTPUT: renaming, predicate: AE
--  OUTPUT: renaming, valid: none

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata -O1
--  OUTPUT: range: CE
--  OUTPUT: base range: CE
--  OUTPUT: overflow: CE
--  OUTPUT: float overflow: CE
--  OUTPUT: modular: CE
--  OUTPUT: representation: CE
--  OUTPUT: representation, scalar: CE
--  OUTPUT: predicate, fixed: AE
--  OUTPUT: predicate, fixed scalar: AE
--  OUTPUT: static predicate: CE
--  OUTPUT: null: CE
--  OUTPUT: nested null: CE
--  OUTPUT: derived: CE
--  OUTPUT: literal: CE
--  OUTPUT: modular literal: CE
--  OUTPUT: component: AE
--  OUTPUT: renaming: CE
--  OUTPUT: renaming, predicate: AE
--  OUTPUT: renaming, valid: none
