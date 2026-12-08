--  Review 4, item 10 (review4/s/b02.adb): when the source of an assignment
--  whose target goes through an optional object has side effects and is
--  the name of a composite object, it is renamed rather than copied before
--  the target is evaluated: no extra deep copy. The calls in the source
--  may still release or replace the optional objects of the target and of
--  the source.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Count;

procedure Opt_Nat_Capture_Rename is
   type Inner is record
      P, Q : Opt_Count.Item;
      V    : Integer := 0;
   end record;
   type Inners is array (1 .. 3) of Inner;
   type Node is record
      Sub  : Inner;
      Arr  : Inners;
      Left : null or Node;
   end record;

   X, Y : null or Node;
   A    : Inners;
   N    : Node;
   C0   : Natural;

   function Mk (V : Integer) return Node is
     (Sub => (V => V, others => <>), Arr => (others => (V => V, others => <>)),
      Left => null);

   function One return Integer is (1);

   function Replace_X return Integer is
   begin
      X := Mk (50);
      return 2;
   end Replace_X;

   function Replace_Y return Integer is
   begin
      Y := Mk (60);
      return 3;
   end Replace_Y;

   procedure Count (S : String) is
   begin
      Put_Line (S & Natural'Image (Opt_Count.Copies - C0));
   end Count;
begin
   A (1).V := 7;
   X := Mk (1);
   Y := Mk (2);

   C0 := Opt_Count.Copies;
   X.Sub := A (One);
   Count ("optional target:");
   C0 := Opt_Count.Copies;
   N.Sub := A (One);
   Count ("plain target:   ");

   C0 := Opt_Count.Copies;
   X.Sub := A (Replace_X);
   Count ("target replaced:");
   Put_Line (X.Sub.V'Image & X.Arr (1).V'Image);

   C0 := Opt_Count.Copies;
   X.Arr (2) := Y.Arr (Replace_Y);
   Count ("source replaced:");
   Put_Line (X.Arr (2).V'Image & Y.Arr (3).V'Image);

   --  The call releases the optional object of the source: its name is
   --  evaluated, with its checks, after the call

   X.Left := Mk (3);
   begin
      X.Sub := X.Left.Arr (Replace_X);
      Put_Line ("no exception");
   exception
      when Constraint_Error =>
         Put_Line ("Constraint_Error" & X.Sub.V'Image);
   end;

   X := null;
   Y := null;
end Opt_Nat_Capture_Rename;

--  TEST: run -gnatX0
--  WITH: support/opt_count.ads support/opt_count.adb
--  VALGRIND
--  OUTPUT: optional target: 2
--  OUTPUT: plain target:    2
--  OUTPUT: target replaced: 2
--  OUTPUT:  0 50
--  OUTPUT: source replaced: 2
--  OUTPUT:  60 60
--  OUTPUT: Constraint_Error 50

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_count.ads support/opt_count.adb
--  VALGRIND
--  OUTPUT: optional target: 2
--  OUTPUT: plain target:    2
--  OUTPUT: target replaced: 2
--  OUTPUT:  0 50
--  OUTPUT: source replaced: 2
--  OUTPUT:  60 60
--  OUTPUT: Constraint_Error 50
