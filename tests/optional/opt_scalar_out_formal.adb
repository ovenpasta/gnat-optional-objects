--  A formal of mode out holds the value of the actual, which has not been
--  checked for the subtype of the formal: this subtype proves nothing where
--  the value of the formal is read before it has been assigned

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Out_Formal is
   function Id (X : Integer) return Integer is (X);
   subtype On is null or Natural; subtype Oi is null or Integer;
   type R is record C : On; end record;
   type Arr is array (1 .. 2) of On;
   I : Oi; W : On; G : Natural := 0;
   procedure In_On (X : On) is null;
   procedure Io_On (X : in out On) is null;
   procedure Io_N (X : in out Natural) is null;
   procedure Ou_On (X : out On) is begin X := 2; end Ou_On;
   procedure Io_Oi (X : in out Oi) is null;
   procedure In_N (X : Natural) is begin G := X; end In_N;
   function Fon (X : On) return On is (X);
   procedure P (K : Integer; X : out On; Done : out Boolean) is
      Y : On renames X;
      function Up return On is (X);
      function Upn return Natural is (X);
   begin
      Done := False;
      case K is
         when 1 => G := X; when 2 => W := X; when 3 => declare Z : constant On := X; begin W := Z; end;
         when 4 => In_On (X); when 5 => Io_On (X); when 6 => In_N (X); when 7 => W := Up; when 8 => G := Upn;
         when 9 => W := Y; when 10 => G := Y; when 11 => Io_On (Y);
         when 12 => declare Z : R := (C => X); begin W := Z.C; end;
         when 13 => declare type Rd is record C : On := X; end record; Z : Rd; begin W := Z.C; end;
         when 14 => declare Z : Arr := (others => X); begin W := Z (1); end;
         when 15 => W := (if Id (1) = 1 then X else null);
         when 16 => W := On'(X); when 17 => G := Natural (X); when 18 => G := Natural'(X);
         when 19 => W := Fon (X);
         when 20 => declare Z : access On := new On'(X); begin W := Z.all; end;
         when 21 => G := (case Id (1) is when 1 => X, when others => 1);
         when 22 => for Q in 1 .. 1 loop declare Z : On := X; begin W := Z; end; end loop;
         when 23 => W := On (Oi (X)); when 24 => declare Z : On renames Y; begin W := Z; end;
         when 25 => declare type A5 is array (1 .. 1) of Natural; Z : A5 := (1 => X); begin G := Z (1); end;
         when 26 => Io_N (Natural (X));
         when 27 => Io_Oi (Oi (X));  --  copy back
         -- no exception below
         when 28 => Ou_On (X); W := X;
         when others => if X in Natural or X in On or X /= -5 then W := null; Put ("BAD"); end if;
      end case;
      Done := True; X := 1;
   exception when Constraint_Error => X := 3; Done := False;
   end P;
   protected Pr is procedure P (X : out On; N : out Natural); entry E (X : out On; N : out Natural); entry F (X : out On; Y : in out On); end Pr;
   protected body Pr is
     procedure P (X : out On; N : out Natural) is begin N := X; X := 1; end P;
     entry E (X : out On; N : out Natural) when True is begin N := X; X := 1; end E;
     entry F (X : out On; Y : in out On) when True is begin Y := X; X := 1; end F;
   end Pr;
   task T is entry E (X : out On; N : out Natural); entry F (X : out On; Y : in out On); end T;
   task body T is begin loop begin select accept E (X : out On; N : out Natural) do N := X; X := 1; end E; or accept F (X : out On; Y : in out On) do Io_On (X); Y := X; X := 1; end F; or terminate; end select; exception when others => null; end; end loop; end T;
   D : Boolean;
begin
   for K in 1 .. 29 loop
      I := Id (-5); W := 9; G := 9;
      P (K, I, D);
      if D /= (K > 27) or (W /= null and then Integer'(W) < 0) or G < 0 then Put_Line ("wrong" & K'Image & D'Image); end if;
   end loop;
   for K in 1 .. 5 loop I := Id (-5); W := 9; G := 9;
      begin case K is when 1 => Pr.P (I, G); when 2 => Pr.E (I, G); when 3 => Pr.F (I, W); when 4 => T.E (I, G); when others => T.F (I, W); end case;
      Put_Line ("wrong entry" & K'Image); exception when Constraint_Error => null; end; end loop;
   Put_Line ("done");
end Opt_Scalar_Out_Formal;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -O2 -gnatn
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata
--  OUTPUT: done
