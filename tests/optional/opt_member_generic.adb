--  Memberships, short circuits and cases of scalar optionals in a generic
--  body whose names are hidden in the scope of the instance, with contracts
--  and formal objects and functions

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Member_Generic is
   package Q is
      Lim : null or Integer := 3;
      function H (X : null or Integer) return null or Integer is (X);
      type E is (A, B, C, D);
      subtype OT is null or E;
      type R is range 0 .. 9;
      generic
         Lo2, Hi2 : Integer; Z : in out OT; with function Fo (X : OT) return OT;
      package G is
         subtype Sg is Integer range Lo2 .. Hi2;
         function M1 (X : OT; Lo, Hi : E) return Boolean;
         function M2 (X : null or R) return Boolean;
         function M3 (X : null or Sg) return Boolean;
         function C1 (X : OT) return Integer;
         function S1 (B : null or Boolean) return Boolean
           with Pre => B in null | True | False, Post => (B in null or else S1'Result = B);
         function M4 (X : null or Integer) return Boolean;
         function M5 return Boolean is (Z in A | B);
         function M6 return Boolean is (Fo (Z) in A | B and then Fo (Z) in Fo (Z) | Fo (Z));
      end G;
   end Q;
   package body Q is
      function K return null or Integer is (2);
      package body G is
         function M1 (X : OT; Lo, Hi : E) return Boolean is (X in Lo .. Hi | null);
         function M2 (X : null or R) return Boolean is (X not in 1 .. R (Lim) and then X in R);
         function M3 (X : null or Sg) return Boolean is (X in Sg);
         function C1 (X : OT) return Integer is
         begin
            if X in E'First | E'Last then return 0; end if;
            case Integer'(E'Pos (X)) is when 1 => return 1; when others => null; end case;
            return (case X is when C => 2, when others => 3);
         exception when Constraint_Error => return -1;
         end C1;
         function S1 (B : null or Boolean) return Boolean is
         begin
            if B in null then return False; end if;
            if B and then H (Lim) in K .. Lim then return True; end if;
            case B is when True => Put_Line ("?"); when False => null; end case;
            return (case B is when True => True, when False => B or else not B) and then B;
         end S1;
         function M4 (X : null or Integer) return Boolean is
           (X in K .. H (Lim) and then X in K | Lim and then Lim in X | null | 3);
      end G;
   end Q;
   Lim, K, H : constant String := "x";
   use Q;
   Zz : OT := B; N : Natural := 0;
   function Id (X : OT) return OT is begin N := N + 1; return X; end Id;
   package I is new Q.G (1, 3, Zz, Id);
begin
   Put_Line (I.M1 (B, A, B)'Image & I.M1 (C, A, B)'Image & I.M1 (null, A, B)'Image);
   Put_Line (I.M2 (3)'Image & I.M2 (4)'Image & I.M2 (null)'Image);
   Put_Line (I.M3 (3)'Image & I.M3 (null)'Image);
   Put_Line (I.C1 (C)'Image & I.C1 (B)'Image & I.C1 (A)'Image);
   Put_Line (I.S1 (True)'Image & I.S1 (False)'Image & I.S1 (null)'Image);
   Put_Line (I.M4 (3)'Image & I.M4 (2)'Image & I.M4 (null)'Image& I.M4 (4)'Image);
   Put_Line (I.M5'Image & I.M6'Image & N'Image); N := 0; Zz := null;
   Put_Line (I.M5'Image & I.M6'Image & N'Image); N := 0; Zz := D;
   Put_Line (I.M5'Image & I.M6'Image & N'Image);
   Put_Line (I.C1 (null)'Image);
exception when Constraint_Error => Put_Line ("CE");
end Opt_Member_Generic;

--  TEST: run -gnatX0 -gnata
--  OUTPUT: TRUEFALSETRUE
--  OUTPUT: FALSETRUEFALSE
--  OUTPUT: TRUEFALSE
--  OUTPUT:  2 1 0
--  OUTPUT: TRUEFALSEFALSE
--  OUTPUT: TRUETRUEFALSEFALSE
--  OUTPUT: TRUETRUE 3
--  OUTPUT: FALSEFALSE 1
--  OUTPUT: FALSEFALSE 1
--  OUTPUT: -1

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: TRUEFALSETRUE
--  OUTPUT: FALSETRUEFALSE
--  OUTPUT: TRUEFALSE
--  OUTPUT:  2 1 0
--  OUTPUT: TRUEFALSEFALSE
--  OUTPUT: TRUETRUEFALSEFALSE
--  OUTPUT: TRUETRUE 3
--  OUTPUT: FALSEFALSE 1
--  OUTPUT: FALSEFALSE 1
--  OUTPUT: -1
