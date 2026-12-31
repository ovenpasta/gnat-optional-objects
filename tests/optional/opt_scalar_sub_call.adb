--  null or S as actual of null or T and conversely, with modes out and in
--  out: copy back in order, aliasing, containers. Use in a nested
--  subprogram, first, of a subtype declared outside of it

with Ada.Text_IO; use Ada.Text_IO; with Ada.Containers.Vectors; with Ada.Containers.Indefinite_Holders;
procedure Opt_Scalar_Sub_Call is
   function Id (X : Integer) return Integer is (X);
   subtype Pos is null or Positive; subtype Int is null or Integer;
   Neg : Int := Id (-1);
   procedure E (N : String) is begin Put_Line ("BAD " & N); end E;
   package Vs is new Ada.Containers.Vectors (Positive, Pos);
   Vv : Vs.Vector;
   P : aliased Pos := 1;
   type AP is access all Pos;
   A : AP := P'Unchecked_Access;
   procedure Swap (X, Y : in out Int) is T : Int := X; begin X := Y; Y := T; end Swap;
   procedure Both (X : in out Int; Y : in out Pos) is begin X := 9; Y := null; end Both;
   type Ar is array (1 .. 3) of Pos;
   Ax : Ar := (1, 2, 3);
   I : Integer := 1;
   subtype Small is Integer range 1 .. 10;
   function Nested (X : Integer) return Boolean is
      Y : null or Small := X;
   begin
      return Y = X;
   end Nested;
   procedure Mv (X : out Int; K : out Integer) is begin K := 3; X := 50; end Mv;
begin
   begin Swap (P, Neg); E ("1"); exception when Constraint_Error => null; end;
   if P /= 1 then E ("1b"); end if;
   A.all := 6; if P /= 6 then E ("2"); end if;
   Neg := -1;
   begin Swap (A.all, Neg); E ("3"); exception when Constraint_Error => null; end;
   Neg := 8; Swap (A.all, Neg); if P /= 8 or Neg /= 6 then E ("4"); end if;
   Mv (Ax (I), I); if Ax /= (50, 2, 3) or I /= 3 then E ("5"); end if;
   Both (Ax (2), Ax (3)); if Ax /= (50, 9, null) then E ("6"); end if;
   Vv.Append (P); Neg := -4;
   begin Vv.Append (Neg); E ("7"); exception when Constraint_Error => null; end;
   if Vv.Element (1) /= 8 then E ("8"); end if;
   if not Nested (3) then E ("9"); end if;
   begin if Nested (11) then null; end if; E ("10"); exception when Constraint_Error => null; end;
   Put_Line ("done");
end Opt_Scalar_Sub_Call;

--  TEST: run -gnatX0
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatVa -O1
--  OUTPUT: done

--  TEST: run -gnatX0 -g -gnatN -O2
--  OUTPUT: done
