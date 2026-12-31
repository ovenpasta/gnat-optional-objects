--  An out or in out actual R.A of a scalar optional type that needs a copy (or
--  is copied for an entry): R stays pinned during the call, as without copy.
--  A callee that replaces or releases R gets Program_Error; the value is not
--  copied to another object.

with Ada.Text_IO; use Ada.Text_IO; with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Scalar_Sub_Inout_Pin is
   subtype On is null or Natural;
   subtype Oi is null or Integer;
   type Rec is record A : On; end record;
   R : null or Rec;
   procedure Rep1 is begin R := Rec'(A => 7); end Rep1;
   procedure Wipe is begin R := null; end Wipe;
   protected Po is
      procedure P (X : in out Oi);
      procedure Pn (X : in out On);
      procedure Po2 (X : out Oi);
      entry En (X : in out Oi);
   end Po;
   protected body Po is
      procedure P (X : in out Oi) is begin Rep1; X := 5; end P;
      procedure Pn (X : in out On) is begin Rep1; X := 5; end Pn;
      procedure Po2 (X : out Oi) is begin Rep1; X := 5; end Po2;
      entry En (X : in out Oi) when True is begin Rep1; X := 5; end En;
   end Po;
   task T is entry E (X : in out Oi); entry F (X : in out On); entry G (X : out Oi); entry Nop (X : in out Oi); end T;
   task body T is
   begin
      loop
         begin
         select accept E (X : in out Oi) do Rep1; X := 5; end E;
         or accept F (X : in out On) do Rep1; X := 5; end F;
         or accept G (X : out Oi) do Wipe; X := 5; end G;
         or accept Nop (X : in out Oi) do X := 6; end Nop;
         or terminate; end select;
         exception when others => null;
         end;
      end loop;
   end T;
   package D is type Tg is tagged null record;
      procedure P (Y : Tg; X : in out Oi); end D;
   package body D is procedure P (Y : Tg; X : in out Oi) is begin Rep1; X := 5; end P; end D;
   Y : D.Tg'Class := D.Tg'(null record);
begin
   for K in 1 .. 9 loop
      R := Rec'(A => 1);
      begin
         case K is
            when 1 => Po.P (R.A);
            when 2 => Po.Pn (R.A);
            when 3 => Po.Po2 (R.A);
            when 4 => Po.En (R.A);
            when 5 => T.E (R.A);
            when 6 => T.F (R.A);
            when 7 => T.G (R.A);
            when 8 => Y.P (R.A);
            when others => T.Nop (R.A);
         end case;
         Put_Line (K'Image & " none " & Boolean'Image (R.A = 5) & Boolean'Image (R.A = 6));
      exception when E : others => Put_Line (K'Image & " " & Exception_Name (E)
         & (if R = null then " null" elsif R.A = 1 then " kept" else " changed"));
      end;
   end loop;
end Opt_Scalar_Sub_Inout_Pin;

--  TEST: run -gnatX0
--  OUTPUT:  1 PROGRAM_ERROR kept
--  OUTPUT:  2 PROGRAM_ERROR kept
--  OUTPUT:  3 PROGRAM_ERROR kept
--  OUTPUT:  4 PROGRAM_ERROR kept
--  OUTPUT:  5 PROGRAM_ERROR kept
--  OUTPUT:  6 PROGRAM_ERROR kept
--  OUTPUT:  7 PROGRAM_ERROR kept
--  OUTPUT:  8 PROGRAM_ERROR kept
--  OUTPUT:  9 none FALSETRUE

--  TEST: run -gnatX0 -O2
--  OUTPUT:  1 PROGRAM_ERROR kept
--  OUTPUT:  2 PROGRAM_ERROR kept
--  OUTPUT:  3 PROGRAM_ERROR kept
--  OUTPUT:  4 PROGRAM_ERROR kept
--  OUTPUT:  5 PROGRAM_ERROR kept
--  OUTPUT:  6 PROGRAM_ERROR kept
--  OUTPUT:  7 PROGRAM_ERROR kept
--  OUTPUT:  8 PROGRAM_ERROR kept
--  OUTPUT:  9 none FALSETRUE

--  TEST: run -gnatX0 -gnatVa -gnata
--  OUTPUT:  1 PROGRAM_ERROR kept
--  OUTPUT:  2 PROGRAM_ERROR kept
--  OUTPUT:  3 PROGRAM_ERROR kept
--  OUTPUT:  4 PROGRAM_ERROR kept
--  OUTPUT:  5 PROGRAM_ERROR kept
--  OUTPUT:  6 PROGRAM_ERROR kept
--  OUTPUT:  7 PROGRAM_ERROR kept
--  OUTPUT:  8 PROGRAM_ERROR kept
--  OUTPUT:  9 none FALSETRUE
