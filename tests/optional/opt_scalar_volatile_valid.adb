--  Validity checks of parameters (-gnatVm, -gnatVi, -gnatVa) copy the value of
--  a volatile scalar optional, converted to the type of the formal, into one
--  more variable: the optional object must still be written after the call
--  (see opt_scalar_volatile_actual.adb)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Volatile_Valid is
   type S1 is range 0 .. 100;
   type S2 is new S1;
   subtype Low is S1 range 0 .. 9;
   subtype O1 is null or Low;
   subtype O2 is null or S2;
   type Rec is record
      A : O1 with Volatile;
   end record;
   type Arr is array (1 .. 2) of O1 with Volatile_Components;
   V   : O1 with Volatile;
   At1 : O1 with Atomic;
   R   : Rec;
   Ar  : Arr;
   B   : null or Rec;
   Too_Big : Boolean;
   J, Ev   : Integer;
   K       : S2;

   function Ix return Integer is
   begin
      Ev := Ev + 1;
      return J;
   end Ix;

   procedure Si (X : in out S2) is
   begin
      J := 2;
      X := (if Too_Big then 50 else X + 1);
   end Si;

   procedure So (X : out S2) is
   begin
      J := 2;
      X := (if Too_Big then 50 else 6);
   end So;

   function Fi (X : in out S2) return S2 is
   begin
      Si (X);
      return X;
   end Fi;

   procedure S1p (X : in out S1) is
   begin
      Si (S2 (X));
   end S1p;

   procedure O2p (X : in out O2) is
   begin
      Si (X);
   end O2p;

   package Pk is
      type Tt is tagged null record;
      procedure D (Y : Tt; X : in out S2);
      type Ifc is limited interface;
      procedure E (S : in out Ifc; X : in out S2) is abstract;
   end Pk;
   package body Pk is
      procedure D (Y : Tt; X : in out S2) is
      begin
         Si (X);
      end D;
   end Pk;
   use Pk;
   Y : Tt'Class := Tt'(null record);

   protected type Pt is new Ifc with
      overriding entry E (X : in out S2);
      procedure P (X : in out S2);
   end Pt;
   protected body Pt is
      entry E (X : in out S2) when True is
      begin
         Si (X);
      end E;
      procedure P (X : in out S2) is
      begin
         Si (X);
      end P;
   end Pt;
   P : aliased Pt;
   I : access Ifc'Class := P'Unchecked_Access;

   task T is
      entry E (X : in out S2);
   end T;
   task body T is
   begin
      loop
         select
            accept E (X : in out S2) do
               Si (X);
            end E;
         or
            terminate;
         end select;
      end loop;
   end T;

   procedure Reset is
   begin
      V := 5; At1 := 5; R.A := 5; Ar := (5, 5); B := Rec'(A => 5);
      J := 1; Ev := 0;
   end Reset;

   Raised : Boolean;

   procedure Check (Call, Object : Integer; Value : O1) is
   begin
      if Value /= (if Too_Big then 5 else 6)
        or else Raised /= Too_Big
        or else Ev /= (if Object = 4 then 1 else 0)
        or else Ar (2) /= 5
      then
         Put_Line ("wrong:" & Call'Image & Object'Image & Too_Big'Image);
      end if;
   end Check;

begin
   for M in Boolean loop
      Too_Big := M;
      Reset; Raised := False;
      begin Si (S2 (V)); exception when Constraint_Error => Raised := True; end;
      Check (1, 1, V);
      Reset; Raised := False;
      begin Si (S2 (At1)); exception when Constraint_Error => Raised := True; end;
      Check (1, 2, At1);
      Reset; Raised := False;
      begin Si (S2 (R.A)); exception when Constraint_Error => Raised := True; end;
      Check (1, 3, R.A);
      Reset; Raised := False;
      begin Si (S2 (Ar (Ix))); exception when Constraint_Error => Raised := True; end;
      Check (1, 4, Ar (1));
      Reset; Raised := False;
      begin Si (S2 (B.A)); exception when Constraint_Error => Raised := True; end;
      Check (1, 5, B.A);
      Reset; Raised := False;
      begin So (S2 (V)); exception when Constraint_Error => Raised := True; end;
      Check (2, 1, V);
      Reset; Raised := False;
      begin So (S2 (At1)); exception when Constraint_Error => Raised := True; end;
      Check (2, 2, At1);
      Reset; Raised := False;
      begin So (S2 (R.A)); exception when Constraint_Error => Raised := True; end;
      Check (2, 3, R.A);
      Reset; Raised := False;
      begin So (S2 (Ar (Ix))); exception when Constraint_Error => Raised := True; end;
      Check (2, 4, Ar (1));
      Reset; Raised := False;
      begin So (S2 (B.A)); exception when Constraint_Error => Raised := True; end;
      Check (2, 5, B.A);
      Reset; Raised := False;
      begin P.P (S2 (V)); exception when Constraint_Error => Raised := True; end;
      Check (4, 1, V);
      Reset; Raised := False;
      begin P.P (S2 (At1)); exception when Constraint_Error => Raised := True; end;
      Check (4, 2, At1);
      Reset; Raised := False;
      begin P.P (S2 (R.A)); exception when Constraint_Error => Raised := True; end;
      Check (4, 3, R.A);
      Reset; Raised := False;
      begin P.P (S2 (Ar (Ix))); exception when Constraint_Error => Raised := True; end;
      Check (4, 4, Ar (1));
      Reset; Raised := False;
      begin P.P (S2 (B.A)); exception when Constraint_Error => Raised := True; end;
      Check (4, 5, B.A);
      Reset; Raised := False;
      begin P.E (S2 (V)); exception when Constraint_Error => Raised := True; end;
      Check (5, 1, V);
      Reset; Raised := False;
      begin P.E (S2 (At1)); exception when Constraint_Error => Raised := True; end;
      Check (5, 2, At1);
      Reset; Raised := False;
      begin P.E (S2 (R.A)); exception when Constraint_Error => Raised := True; end;
      Check (5, 3, R.A);
      Reset; Raised := False;
      begin P.E (S2 (Ar (Ix))); exception when Constraint_Error => Raised := True; end;
      Check (5, 4, Ar (1));
      Reset; Raised := False;
      begin P.E (S2 (B.A)); exception when Constraint_Error => Raised := True; end;
      Check (5, 5, B.A);
      Reset; Raised := False;
      begin T.E (S2 (V)); exception when Constraint_Error => Raised := True; end;
      Check (6, 1, V);
      Reset; Raised := False;
      begin T.E (S2 (At1)); exception when Constraint_Error => Raised := True; end;
      Check (6, 2, At1);
      Reset; Raised := False;
      begin T.E (S2 (R.A)); exception when Constraint_Error => Raised := True; end;
      Check (6, 3, R.A);
      Reset; Raised := False;
      begin T.E (S2 (Ar (Ix))); exception when Constraint_Error => Raised := True; end;
      Check (6, 4, Ar (1));
      Reset; Raised := False;
      begin T.E (S2 (B.A)); exception when Constraint_Error => Raised := True; end;
      Check (6, 5, B.A);
      Reset; Raised := False;
      begin K := Fi (S2 (V)); exception when Constraint_Error => Raised := True; end;
      Check (7, 1, V);
      Reset; Raised := False;
      begin K := Fi (S2 (At1)); exception when Constraint_Error => Raised := True; end;
      Check (7, 2, At1);
      Reset; Raised := False;
      begin K := Fi (S2 (R.A)); exception when Constraint_Error => Raised := True; end;
      Check (7, 3, R.A);
      Reset; Raised := False;
      begin K := Fi (S2 (Ar (Ix))); exception when Constraint_Error => Raised := True; end;
      Check (7, 4, Ar (1));
      Reset; Raised := False;
      begin K := Fi (S2 (B.A)); exception when Constraint_Error => Raised := True; end;
      Check (7, 5, B.A);
      Reset; Raised := False;
      begin if Fi (S2 (V)) = 0 then null; end if; exception when Constraint_Error => Raised := True; end;
      Check (8, 1, V);
      Reset; Raised := False;
      begin if Fi (S2 (At1)) = 0 then null; end if; exception when Constraint_Error => Raised := True; end;
      Check (8, 2, At1);
      Reset; Raised := False;
      begin if Fi (S2 (R.A)) = 0 then null; end if; exception when Constraint_Error => Raised := True; end;
      Check (8, 3, R.A);
      Reset; Raised := False;
      begin if Fi (S2 (Ar (Ix))) = 0 then null; end if; exception when Constraint_Error => Raised := True; end;
      Check (8, 4, Ar (1));
      Reset; Raised := False;
      begin if Fi (S2 (B.A)) = 0 then null; end if; exception when Constraint_Error => Raised := True; end;
      Check (8, 5, B.A);
      Reset; Raised := False;
      begin Y.D (S2 (V)); exception when Constraint_Error => Raised := True; end;
      Check (9, 1, V);
      Reset; Raised := False;
      begin Y.D (S2 (At1)); exception when Constraint_Error => Raised := True; end;
      Check (9, 2, At1);
      Reset; Raised := False;
      begin Y.D (S2 (R.A)); exception when Constraint_Error => Raised := True; end;
      Check (9, 3, R.A);
      Reset; Raised := False;
      begin Y.D (S2 (Ar (Ix))); exception when Constraint_Error => Raised := True; end;
      Check (9, 4, Ar (1));
      Reset; Raised := False;
      begin Y.D (S2 (B.A)); exception when Constraint_Error => Raised := True; end;
      Check (9, 5, B.A);
      Reset; Raised := False;
      begin I.E (S2 (V)); exception when Constraint_Error => Raised := True; end;
      Check (10, 1, V);
      Reset; Raised := False;
      begin I.E (S2 (At1)); exception when Constraint_Error => Raised := True; end;
      Check (10, 2, At1);
      Reset; Raised := False;
      begin I.E (S2 (R.A)); exception when Constraint_Error => Raised := True; end;
      Check (10, 3, R.A);
      Reset; Raised := False;
      begin I.E (S2 (Ar (Ix))); exception when Constraint_Error => Raised := True; end;
      Check (10, 4, Ar (1));
      Reset; Raised := False;
      begin I.E (S2 (B.A)); exception when Constraint_Error => Raised := True; end;
      Check (10, 5, B.A);
      Reset; Raised := False;
      begin select P.E (S2 (V)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (11, 1, V);
      Reset; Raised := False;
      begin select P.E (S2 (At1)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (11, 2, At1);
      Reset; Raised := False;
      begin select P.E (S2 (R.A)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (11, 3, R.A);
      Reset; Raised := False;
      begin select P.E (S2 (Ar (Ix))); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (11, 4, Ar (1));
      Reset; Raised := False;
      begin select P.E (S2 (B.A)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (11, 5, B.A);
      Reset; Raised := False;
      begin select T.E (S2 (V)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (12, 1, V);
      Reset; Raised := False;
      begin select T.E (S2 (At1)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (12, 2, At1);
      Reset; Raised := False;
      begin select T.E (S2 (R.A)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (12, 3, R.A);
      Reset; Raised := False;
      begin select T.E (S2 (Ar (Ix))); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (12, 4, Ar (1));
      Reset; Raised := False;
      begin select T.E (S2 (B.A)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (12, 5, B.A);
      Reset; Raised := False;
      begin select I.E (S2 (V)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (13, 1, V);
      Reset; Raised := False;
      begin select I.E (S2 (At1)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (13, 2, At1);
      Reset; Raised := False;
      begin select I.E (S2 (R.A)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (13, 3, R.A);
      Reset; Raised := False;
      begin select I.E (S2 (Ar (Ix))); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (13, 4, Ar (1));
      Reset; Raised := False;
      begin select I.E (S2 (B.A)); or delay 20.0; end select; exception when Constraint_Error => Raised := True; end;
      Check (13, 5, B.A);
      Reset; Raised := False;
      begin S1p (V); exception when Constraint_Error => Raised := True; end;
      Check (14, 1, V);
      Reset; Raised := False;
      begin S1p (At1); exception when Constraint_Error => Raised := True; end;
      Check (14, 2, At1);
      Reset; Raised := False;
      begin S1p (R.A); exception when Constraint_Error => Raised := True; end;
      Check (14, 3, R.A);
      Reset; Raised := False;
      begin S1p (Ar (Ix)); exception when Constraint_Error => Raised := True; end;
      Check (14, 4, Ar (1));
      Reset; Raised := False;
      begin S1p (B.A); exception when Constraint_Error => Raised := True; end;
      Check (14, 5, B.A);
      Reset; Raised := False;
      begin O2p (O2 (V)); exception when Constraint_Error => Raised := True; end;
      Check (15, 1, V);
      Reset; Raised := False;
      begin O2p (O2 (At1)); exception when Constraint_Error => Raised := True; end;
      Check (15, 2, At1);
      Reset; Raised := False;
      begin O2p (O2 (R.A)); exception when Constraint_Error => Raised := True; end;
      Check (15, 3, R.A);
      Reset; Raised := False;
      begin O2p (O2 (Ar (Ix))); exception when Constraint_Error => Raised := True; end;
      Check (15, 4, Ar (1));
      Reset; Raised := False;
      begin O2p (O2 (B.A)); exception when Constraint_Error => Raised := True; end;
      Check (15, 5, B.A);
   end loop;
   Put_Line ("done");
end Opt_Scalar_Volatile_Valid;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -gnatVm
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -gnatVim -O2
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -gnatVa -gnata
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatws -gnatVa -O2 -gnatn
--  OUTPUT: done
