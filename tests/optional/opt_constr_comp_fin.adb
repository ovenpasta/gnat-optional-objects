--  Constrained subtypes of null or an array or record with controlled
--  components: every value is finalized exactly once, also when a check fails

with Ada.Finalization;
with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Constr_Comp_Fin is
   Live : Integer := 0;

   package Counted is
      type Ctrl is new Ada.Finalization.Controlled with record
         V : Integer := 0;
      end record;
      procedure Initialize (X : in out Ctrl);
      procedure Adjust (X : in out Ctrl);
      procedure Finalize (X : in out Ctrl);
   end Counted;

   package body Counted is
      procedure Initialize (X : in out Ctrl) is
      begin
         Live := Live + 1;
      end Initialize;

      procedure Adjust (X : in out Ctrl) is
      begin
         Live := Live + 1;
      end Adjust;

      procedure Finalize (X : in out Ctrl) is
      begin
         Live := Live - 1;
      end Finalize;
   end Counted;

   use Counted;

   type Arr is array (Positive range <>) of Ctrl;
   subtype OA is null or Arr;
   subtype A2 is null or Arr (1 .. 2);

   type Drec (D : Integer) is record
      C : Ctrl;
      N : null or String (1 .. 2);
   end record;
   subtype R5 is null or Drec (5);

   type Tag (D : Integer) is tagged record
      C : Ctrl;
   end record;
   subtype T5 is null or Tag (5);

   function Make (F, L : Integer) return OA is
      T : Arr (F .. L);
   begin
      T (F).V := F;
      return T;
   end Make;

   function Make_R (D : Integer) return null or Drec is
      C : Ctrl;
   begin
      return Drec'(D, C, "zz");
   end Make_R;

   function Make_T (D : Integer) return null or Tag is
      C : Ctrl;
   begin
      return Tag'(D, C);
   end Make_T;

   type Rec is record
      F : A2 := Make (6, 7);
      G : R5 := Make_R (5);
      H : T5 := Make_T (5);
   end record;
   type Vec is array (1 .. 3) of A2;

   procedure Check (X : A2) is
   begin
      if X /= null and then X'First /= 1 then
         Put_Line ("wrong bounds");
      end if;
   end Check;

   procedure Change (X : in out A2) is
   begin
      X := Make (8, 9);
   end Change;

   procedure Test is
      R : Rec;
      S : Rec := (Make (4, 5), Make_R (5), Make_T (5));
      V : Vec := (Make (2, 3), null, Make (1, 2));
      W : constant Vec := (others => Make (5, 6));
      X : A2 := Make (3, 4);
      Y : OA := Make (3, 4);
      T : T5 := Make_T (5);
   begin
      for E of V loop
         Check (E);
      end loop;
      Check (W (3));
      Check (R.F);
      Check (S.F);
      Check (X);
      Check (Y);
      Change (Y);
      Change (X);
      X := Y;
      X := Make (8, 9);
      R := (X, Make_R (5), T);
      V := (others => X);
      V (2) := Y;

      for K in 1 .. 7 loop
         begin
            case K is
               when 1 => X := Make (1, 3);
               when 2 => Check (Make (1, 3));
               when 3 => R := (Make (1, 3), null, null);
               when 4 => V := (Make (1, 2), Make (1, 3), null);
               when 5 => S.G := Make_R (4);
               when 6 => T := Make_T (4);
               when others => X := A2'(Make (2, 3));
            end case;
            Put_Line ("no exception" & K'Image);
         exception
            when Constraint_Error =>
               Put_Line ("CE" & K'Image);
         end;
      end loop;
   end Test;
begin
   Test;
   Put_Line ("live" & Live'Image);
end Opt_Constr_Comp_Fin;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
--  OUTPUT: live 0
--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  VALGRIND
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
--  OUTPUT: live 0
