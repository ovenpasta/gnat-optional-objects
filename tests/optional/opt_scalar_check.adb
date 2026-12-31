--  The null check of a scalar optional: assignment, parameter, return,
--  initialization, only where the value is evaluated, prefix evaluated once

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Scalar_Check_P; use Opt_Scalar_Check_P;
procedure Opt_Scalar_Check is
   M1 : Maybe;
   N  : null or Integer;
   C  : null or Color;
   Po : null or Pos;
   K  : Integer := 0;
   Calls : Natural := 0;
   type Arr is array (1 .. 3) of null or Integer;
   A : Arr;
   function Idx return Integer is
   begin
      Calls := Calls + 1;
      return 2;
   end Idx;
   function G return null or Integer is
   begin
      Calls := Calls + 1;
      return null;
   end G;
   procedure Take (I : Integer) is
   begin
      Put_Line ("took" & I'Image);
   end Take;
   procedure Bump (I : in out Integer) is
   begin
      I := I + 1;
   end Bump;
   procedure Out5 (I : out Integer) is
   begin
      I := 5;
   end Out5;
   function Ret return Integer is
   begin
      return N;
   end Ret;
begin
   P (N);
   P (Lib_Null);
   P (Lib_Five);
   P (Lib_Explicit);
   D;
   D (null);
   P (F (0));
   P (F (2));
   Q (C, Po);
   Put_Line (Boolean'Image (C = Red) & Boolean'Image (Po = null));
   Q (C, Po);
   Put_Line (Boolean'Image (C = null) & Boolean'Image (Po = 10));
   Put_Line (Boolean'Image (Lib_R = (C => null, P => null))
             & Boolean'Image (Lib_Pos = null)
             & Boolean'Image (E = null));
   E := 4;
   Put_Line (Boolean'Image (E = 4));
   begin
      K := N;
      Put_Line ("no");
   exception
      when Constraint_Error => Put_Line ("CE assign");
   end;
   begin
      Take (N);
   exception
      when Constraint_Error => Put_Line ("CE param");
   end;
   begin
      K := Ret;
      Put_Line ("no");
   exception
      when Constraint_Error => Put_Line ("CE return");
   end;
   begin
      Bump (N);
      Put_Line ("no");
   exception
      when Constraint_Error => Put_Line ("CE in out");
   end;
   begin
      Out5 (N);
      Put_Line ("no");
   exception
      when Constraint_Error => Put_Line ("CE out");
   end;
   N := 1;
   Bump (N);
   Out5 (N);
   P (N);
   N := null;
   if K /= 0 and then N = K then
      Put_Line ("no");
   end if;
   if K = 1 and then Integer (K) = F (0) then
      Put_Line ("no");
   end if;
   declare
      B : Boolean := K = 123;
      V : Integer;
   begin
      if B and then Ret = 1 then
         Put_Line ("no");
      end if;
      V := (if B then Ret else 7);
      Put_Line ("lazy" & V'Image);
      V := (case K is when 123 => Ret, when others => 8);
      Put_Line ("lazy" & V'Image);
   end;
   begin
      Take (G);
   exception
      when Constraint_Error => Put_Line ("CE call" & Calls'Image);
   end;
   Calls := 0;
   begin
      Take (A (Idx));
   exception
      when Constraint_Error => Put_Line ("CE index" & Calls'Image);
   end;
   A (2) := 6;
   Calls := 0;
   Take (A (Idx));
   K := A (Idx) ;
   Put_Line (Boolean'Image (A (Idx) = 6) & Boolean'Image (A (Idx) = A (Idx))
             & Calls'Image);
   begin
      declare
         V : Integer := F (0);
      begin
         Put_Line (V'Image);
      end;
   exception
      when Constraint_Error => Put_Line ("CE init");
   end;
   declare
      BO : null or Boolean;
      FO : null or Float;
      CO : null or Color;
      B  : Boolean;
      F  : Float;
      CL : Color;
   begin
      begin
         B := BO;
         Put_Line (B'Image);
      exception
         when Constraint_Error => Put_Line ("CE Boolean");
      end;
      begin
         if BO then
            Put_Line ("no");
         end if;
      exception
         when Constraint_Error => Put_Line ("CE condition");
      end;
      begin
         F := FO;
         Put_Line (F'Image);
      exception
         when Constraint_Error => Put_Line ("CE Float");
      end;
      begin
         CL := CO;
         Put_Line (CL'Image);
      exception
         when Constraint_Error => Put_Line ("CE enumeration");
      end;
      BO := False;
      if Boolean'(BO) or else Calls < 0 then
         Put_Line ("no");
      end if;
      B := Calls < 0 and then Boolean'(BO);
      CO := null;
      B := Calls < 0 and then CO = Color'(Red) and then CO /= null;
      Put_Line (B'Image);
   end;
end Opt_Scalar_Check;

--  TEST: run -gnatX0
--  WITH: support/opt_scalar_check_p.ads support/opt_scalar_check_p.adb
--  VALGRIND
--  OUTPUT: P null
--  OUTPUT: P null
--  OUTPUT: P 5
--  OUTPUT: P null
--  OUTPUT: P 3
--  OUTPUT: P null
--  OUTPUT: P null
--  OUTPUT: P 2
--  OUTPUT: TRUETRUE
--  OUTPUT: TRUETRUE
--  OUTPUT: TRUETRUETRUE
--  OUTPUT: TRUE
--  OUTPUT: CE assign
--  OUTPUT: CE param
--  OUTPUT: CE return
--  OUTPUT: CE in out
--  OUTPUT: CE out
--  OUTPUT: P 5
--  OUTPUT: lazy 7
--  OUTPUT: lazy 8
--  OUTPUT: CE call 1
--  OUTPUT: CE index 1
--  OUTPUT: took 6
--  OUTPUT: TRUETRUE 5
--  OUTPUT: CE init
--  OUTPUT: CE Boolean
--  OUTPUT: CE condition
--  OUTPUT: CE Float
--  OUTPUT: CE enumeration
--  OUTPUT: FALSE
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_scalar_check_p.ads support/opt_scalar_check_p.adb
--  VALGRIND
--  OUTPUT: P null
--  OUTPUT: P null
--  OUTPUT: P 5
--  OUTPUT: P null
--  OUTPUT: P 3
--  OUTPUT: P null
--  OUTPUT: P null
--  OUTPUT: P 2
--  OUTPUT: TRUETRUE
--  OUTPUT: TRUETRUE
--  OUTPUT: TRUETRUETRUE
--  OUTPUT: TRUE
--  OUTPUT: CE assign
--  OUTPUT: CE param
--  OUTPUT: CE return
--  OUTPUT: CE in out
--  OUTPUT: CE out
--  OUTPUT: P 5
--  OUTPUT: lazy 7
--  OUTPUT: lazy 8
--  OUTPUT: CE call 1
--  OUTPUT: CE index 1
--  OUTPUT: took 6
--  OUTPUT: TRUETRUE 5
--  OUTPUT: CE init
--  OUTPUT: CE Boolean
--  OUTPUT: CE condition
--  OUTPUT: CE Float
--  OUTPUT: CE enumeration
--  OUTPUT: FALSE
--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_scalar_check_p.ads support/opt_scalar_check_p.adb
--  VALGRIND
--  OUTPUT: P null
--  OUTPUT: P null
--  OUTPUT: P 5
--  OUTPUT: P null
--  OUTPUT: P 3
--  OUTPUT: P null
--  OUTPUT: P null
--  OUTPUT: P 2
--  OUTPUT: TRUETRUE
--  OUTPUT: TRUETRUE
--  OUTPUT: TRUETRUETRUE
--  OUTPUT: TRUE
--  OUTPUT: CE assign
--  OUTPUT: CE param
--  OUTPUT: CE return
--  OUTPUT: CE in out
--  OUTPUT: CE out
--  OUTPUT: P 5
--  OUTPUT: lazy 7
--  OUTPUT: lazy 8
--  OUTPUT: CE call 1
--  OUTPUT: CE index 1
--  OUTPUT: took 6
--  OUTPUT: TRUETRUE 5
--  OUTPUT: CE init
--  OUTPUT: CE Boolean
--  OUTPUT: CE condition
--  OUTPUT: CE Float
--  OUTPUT: CE enumeration
--  OUTPUT: FALSE
