--  More places where a value takes the subtype null or S: aggregates, delta
--  aggregates, iterators, slices, concatenation, variants

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Sub_Place is
   function Id (X : Integer) return Integer is (X);
   subtype Pos is null or Positive;
   type Vec is array (Positive range <>) of null or Positive;
   type Node; type Link is access Node;
   type Node is record V : null or Positive; N : Link; end record;
   type Vr (K : Integer := 1) is record
      case K is when 1 => A : null or Positive := 1; when others => B : Vec (1 .. 3) := (others => 2); end case;
   end record;
   Neg : null or Integer := Id (-1);
   Nop : null or Integer;
   procedure E (N : String) is begin Put_Line ("BAD " & N); end E;
   L : Link := new Node'(5, null);
   V : Vec (1 .. 3) := (1, 2, null);
   R : Vr;
   function Sum (X : Vec) return Integer is
      S : Integer := 0;
   begin for I of X loop if I /= null then declare J : Integer := I; begin S := S + J; end; end if; end loop; return S; end Sum;
   function Rec (N : null or Natural) return null or Natural is
     (if N = 0 then null elsif N = 1 then N else Rec (Integer'(N) - 1));
begin
   if Sum (V) /= 3 or Sum (V & Pos'(4)) /= 7 then E ("sum"); end if;
   begin V := (1, Neg, 3); E ("1"); exception when Constraint_Error => null; end;
   begin L.V := Neg; E ("2"); exception when Constraint_Error => null; end;
   begin L.all := (Neg, null); E ("3"); exception when Constraint_Error => null; end;
   begin L := new Node'(V => Neg, N => L); E ("4"); exception when Constraint_Error => null; end;
   begin R := (K => 2, B => (1 | 2 => Neg, 3 => null)); E ("5"); exception when Constraint_Error => null; end;
   begin R := (R with delta A => Neg); E ("6"); exception when Constraint_Error => null; end;
   begin V := (V with delta 2 => Neg); E ("7"); exception when Constraint_Error => null; end;
   begin for I of V loop I := Neg; end loop; E ("8"); exception when Constraint_Error => null; end;
   begin V (1 .. 2) := (Nop, Neg); E ("9"); exception when Constraint_Error => null; end;
   begin V := V (1 .. 2) & Neg; E ("10"); exception when Constraint_Error => null; end;
   begin V := [for I in 1 .. 3 => (if I = 2 then Neg else Nop)]; E ("11"); exception when Constraint_Error => null; end;
   begin declare X : constant Pos := (raise Program_Error); begin E ("12"); end; exception when Program_Error => null; end;
   begin declare X : Vec := (1 .. Id (2) => Neg); begin E ("13"); end; exception when Constraint_Error => null; end;
   if V /= (1, 2, null) then E ("V changed"); end if;
   if Rec (4) /= 1 then E ("rec"); end if;
   begin if Rec (-4) = 1 then E ("rec"); end if; E ("14"); exception when Constraint_Error => null; end;
   Put_Line ("done");
end Opt_Scalar_Sub_Place;

--  TEST: run -gnatX0
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatVa -O1
--  OUTPUT: done
