--  S'(V), where S is an optional subtype with a predicate, in the places where
--  its value is built in place: the predicate is checked, and the temporary
--  that holds the checked value is finalized, also in a branch of a
--  conditional expression. "Live" counts the controlled values.

with Ada.Assertions; use Ada.Assertions;
with Ada.Finalization;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Constr_Comp_Qualown is
   Live : Integer := 0;

   package Counted is
      type Rec is new Ada.Finalization.Controlled with record
         V : Integer := 1;
      end record;
      procedure Initialize (X : in out Rec);
      procedure Adjust (X : in out Rec);
      procedure Finalize (X : in out Rec);
   end Counted;

   package body Counted is
      procedure Initialize (X : in out Rec) is
      begin
         Live := Live + 1;
      end Initialize;

      procedure Adjust (X : in out Rec) is
      begin
         Live := Live + 1;
      end Adjust;

      procedure Finalize (X : in out Rec) is
      begin
         Live := Live - 1;
      end Finalize;
   end Counted;

   use Counted;

   subtype O is null or Rec;
   subtype S is O with Dynamic_Predicate => S.V > 0;

   type Vec is array (1 .. 2) of O;
   type Pair is record
      N : Integer;
      C : O;
   end record;

   I : Integer := 1;

   procedure Check (N : Integer; Val : Integer) is
      V : Rec;

      procedure Test is
         Opt : O;

         type Def_Value is record
            C : O := S'(V);
         end record;

         type Def_Opt is record
            C : O := S'(Opt);
         end record;

         type Def_Vec is record
            C : Vec := (others => S'(V));
         end record;

         type Def_If is record
            C : O := S'((if I = 1 then V else null));
         end record;

         function Ext return O is
         begin
            return R : O := (if I = 1 then S'(V) else null) do
               null;
            end return;
         end Ext;

      begin
         V.V := Val;
         Opt := V;

         case N is
            when 1  => declare X : Vec := (others => S'(V)); begin null; end;
            when 2  => declare X : Vec := (S'(V), null); begin null; end;
            when 3  => declare X : Def_Value; begin null; end;
            when 4  => declare X : Def_Opt; begin null; end;
            when 5  => declare X : Def_Vec; begin null; end;
            when 6  => declare X : Def_If; begin null; end;
            when 7  => declare X : O := Ext; begin null; end;
            when 8  =>
               declare
                  X : Vec;
               begin
                  X := (1 => null, 2 => (if I = 1 then S'(V) else null));
                  X := (1 => null, 2 => (if I = 1 then S'(V) else null));
               end;
            when 9  =>
               declare
                  X : Pair;
               begin
                  X := (1, (case I is when 1 => S'(V), when others => null));
               end;
            when others =>
               I := 0;
               while I < 3
                 and then (if I < 2 then S'(V) else S'(Opt)) /= null
               loop
                  I := I + 1;
               end loop;
               I := 1;
         end case;

         Put (" ok");
      end Test;

   begin
      Test;
   exception
      when Assertion_Error =>
         I := 1;
         Put (" AE");
   end Check;

begin
   for N in 1 .. 10 loop
      Put (N'Image & ":");
      Check (N, 5);
      Put (Live'Image);
      Check (N, -5);
      New_Line;
   end loop;

   Put_Line ("Live" & Live'Image);
end Opt_Constr_Comp_Qualown;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT:  1: ok 0 AE
--  OUTPUT:  2: ok 0 AE
--  OUTPUT:  3: ok 0 AE
--  OUTPUT:  4: ok 0 AE
--  OUTPUT:  5: ok 0 AE
--  OUTPUT:  6: ok 0 AE
--  OUTPUT:  7: ok 0 AE
--  OUTPUT:  8: ok 0 AE
--  OUTPUT:  9: ok 0 AE
--  OUTPUT:  10: ok 0 AE
--  OUTPUT: Live 0

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  VALGRIND
--  OUTPUT:  1: ok 0 AE
--  OUTPUT:  2: ok 0 AE
--  OUTPUT:  3: ok 0 AE
--  OUTPUT:  4: ok 0 AE
--  OUTPUT:  5: ok 0 AE
--  OUTPUT:  6: ok 0 AE
--  OUTPUT:  7: ok 0 AE
--  OUTPUT:  8: ok 0 AE
--  OUTPUT:  9: ok 0 AE
--  OUTPUT:  10: ok 0 AE
--  OUTPUT: Live 0

--  TEST: run -gnatX0 -gnata -gnatVa
--  VALGRIND
--  OUTPUT:  1: ok 0 AE
--  OUTPUT:  2: ok 0 AE
--  OUTPUT:  3: ok 0 AE
--  OUTPUT:  4: ok 0 AE
--  OUTPUT:  5: ok 0 AE
--  OUTPUT:  6: ok 0 AE
--  OUTPUT:  7: ok 0 AE
--  OUTPUT:  8: ok 0 AE
--  OUTPUT:  9: ok 0 AE
--  OUTPUT:  10: ok 0 AE
--  OUTPUT: Live 0
