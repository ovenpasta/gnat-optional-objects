--  null or S and out parameters: the value of the actual is passed without a
--  check for mode out, with a check for mode in out, and the value of the
--  formal is checked against the subtype of the actual after the call

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Sub_Out is
   function Id (X : Integer) return Integer is (X);
   subtype OI is null or Integer;
   subtype ON is null or Natural;
   subtype OS is null or Integer range -10 .. 10;

   Neg : null or Integer := Id (-5);

   procedure Set (X : out ON; V : Integer) is begin X := V; end Set;
   procedure Keep (X : out ON) is null;
   procedure Int (X : out OI; V : Integer) is begin X := V; end Int;
   procedure Io (X : in out ON) is begin X := 1; end Io;

   package P is
      type R is tagged null record;
      procedure D_Set (Y : R; X : out ON; V : Integer);
      procedure D_Io (Y : R; X : in out ON);
   end P;
   package body P is
      procedure D_Set (Y : R; X : out ON; V : Integer) is begin X := V; end;
      procedure D_Io (Y : R; X : in out ON) is begin X := 1; end D_Io;
   end P;

   protected Q is
      procedure P_Set (X : out ON; V : Integer);
      procedure P_Io (X : in out ON);
      entry E_Set (X : out ON; V : Integer);
      entry E_Io (X : in out ON);
   end Q;
   protected body Q is
      procedure P_Set (X : out ON; V : Integer) is begin X := V; end P_Set;
      procedure P_Io (X : in out ON) is begin X := 1; end P_Io;
      entry E_Set (X : out ON; V : Integer) when True is
      begin X := V; end E_Set;
      entry E_Io (X : in out ON) when True is begin X := 1; end E_Io;
   end Q;

   task T is
      entry T_Set (X : out ON; V : Integer);
      entry T_Io (X : in out ON);
   end T;
   task body T is
   begin
      loop
         select
            accept T_Set (X : out ON; V : Integer) do X := V; end T_Set;
         or
            accept T_Io (X : in out ON) do X := 1; end T_Io;
         or
            terminate;
         end select;
      end loop;
   end T;

   Z : P.R;
   A : array (1 .. 2) of OI;
   I : OI;
   S : OS;

   type Kind is range 1 .. 18;
   procedure Call (K : Kind; V : Integer) is
   begin
      I := Neg;
      S := Neg;
      A := (others => Neg);
      case K is
         when 1  => Set (I, V);
         when 2  => Set (S, V); I := S;
         when 3  => Set (A (Id (2)), V); I := A (2);
         when 4  => Set (ON (I), V);
         when 5  => P.D_Set (P.R'Class (Z), I, V);
         when 6  => P.D_Set (P.R'Class (Z), S, V); I := S;
         when 7  => Q.P_Set (S, V); I := S;
         when 8  => Q.E_Set (I, V);
         when 9  => Q.E_Set (S, V); I := S;
         when 10 => Q.E_Set (ON (S), V); I := S;
         when 11 => T.T_Set (I, V);
         when 12 => T.T_Set (S, V); I := S;
         when 13 =>
            select T.T_Set (S, V); I := S;
            or delay 30.0; Put_Line ("timeout");
            end select;
         when 14 =>
            select Q.E_Set (S, V); I := S;
            then abort delay 30.0;
            end select;
         when 15 => Int (S, V); I := S;
         when 16 => Int (ON (S), V); I := S;
         when 17 => Set (ON (S), V); I := S;
         when 18 => Int (I, V);
      end case;
   end Call;

   generic
      with procedure Run;
   procedure Raises (Name : String);
   procedure Raises (Name : String) is
   begin
      Run;
      Put_Line ("no exception: " & Name);
   exception
      when Constraint_Error => null;
   end Raises;

   procedure Io1 is begin Io (I); end Io1;
   procedure Io2 is begin P.D_Io (P.R'Class (Z), S); end Io2;
   procedure Io3 is begin Q.P_Io (S); end Io3;
   procedure Io4 is begin Q.E_Io (I); end Io4;
   procedure Io5 is begin T.T_Io (S); end Io5;
   procedure R1 is new Raises (Io1);
   procedure R2 is new Raises (Io2);
   procedure R3 is new Raises (Io3);
   procedure R4 is new Raises (Io4);
   procedure R5 is new Raises (Io5);

begin
   for K in Kind loop
      begin
         Call (K, 7);
         if I /= 7 then
            Put_Line ("wrong value" & K'Image);
         end if;
      exception
         when Constraint_Error => Put_Line ("exception" & K'Image);
      end;

      --  11 is a value of the formal, but not of S

      if K in 2 | 6 | 7 | 9 | 10 | 12 .. 17 then
         begin
            Call (K, 11);
            Put_Line ("no exception" & K'Image);
         exception
            when Constraint_Error =>
               if S /= Neg then
                  Put_Line ("actual modified" & K'Image);
               end if;
         end;
      end if;
   end loop;

   I := Neg;
   S := Neg;
   Keep (I);
   Keep (S);
   if I /= Neg or else S /= Neg then
      Put_Line ("wrong value after Keep");
   end if;
   R1 ("in out");
   R2 ("in out, dispatching");
   R3 ("in out, protected");
   R4 ("in out, protected entry");
   R5 ("in out, task entry");
   Put_Line ("done");
end Opt_Scalar_Sub_Out;

--  TEST: run -gnatX0
--  OUTPUT: done

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatVa -O1
--  OUTPUT: done
