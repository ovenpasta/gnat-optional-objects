--  Support of opt_pin_cond_operand.adb (review8 a/s13 ctl3)
with Ada.Finalization;
package Opt_Pin_Cop_P is
   type Ctl is new Ada.Finalization.Controlled with record
      I : Integer := 1;
   end record;
   type Arr is array (Positive range <>) of Integer;
   type Kind is (Big, Small);
   type Inner is record
      K : Integer := 7;
   end record;
   type R (N : Natural; D : Kind) is record
      A : Arr (1 .. N) := (others => 5);
      C : null or Inner;
      case D is
         when Big   => B : Arr (1 .. 100_000) := (others => 9);
         when Small => null;
      end case;
   end record;
   subtype Opt_R is null or R;
   Y : Opt_R;
   MMode : Integer := 0;
   --  What Make does to Y: 0 = Y := null, 1 = Y := a shorter value
   function Make return Ctl;
   procedure Reset;
   function Nuke_Str return String;
   type Rec2 is record
      I : Integer := 1;
      S : String (1 .. 3) := "abc";
   end record;
   function Nuke_Rec return Rec2;
   function Nuke_Int return Integer;
end Opt_Pin_Cop_P;
