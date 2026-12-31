--  The predicate of a subtype that includes null is checked for the default
--  expression of a component, and before an assignment, which has no effect
--  if the check fails. Also for a predicate declared in a generic body.

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;
procedure Opt_Pred_Component is
   subtype O is null or Integer;
   subtype S is O with Predicate => S /= 7;
   subtype N is O with Predicate => N /= 8;

   function Id (X : Integer) return Integer is (X);

   type R1 is record C : S := 7; end record;
   type R2 is record C : N := 8; end record;
   type R3 is record C : S range 1 .. 9 := 7; end record;
   type R5 is record C : S := Id (7); end record;

   generic
      type T is private;
      Name : String;
   procedure Declare_Object;

   procedure Declare_Object is
   begin
      declare
         X : T;
      begin
         Put_Line ("FAIL " & Name);
      end;
   exception
      when Assertion_Error => null;
   end Declare_Object;

   procedure P1 is new Declare_Object (R1, "S");
   procedure P2 is new Declare_Object (R2, "N");
   procedure P3 is new Declare_Object (R3, "range");
   procedure P5 is new Declare_Object (R5, "call");

   generic
      Low : Integer;
   package G is
      procedure Run;
   end G;

   package body G is
      subtype T is O
        with Dynamic_Predicate => T = null or else Integer'(T) >= Low;
      subtype U is T with Dynamic_Predicate => U /= 4;

      procedure Run is
         A : T := 5;
         B : U := 6;
      begin
         A := null;
         A := 5;
         begin
            A := Id (1);
            Put_Line ("FAIL A");
         exception
            when Assertion_Error => null;
         end;
         begin
            B := Id (4);
            Put_Line ("FAIL B");
         exception
            when Assertion_Error => null;
         end;
         Put_Line (Integer'Image (A) & Integer'Image (B));
      end Run;
   end G;

   package I is new G (2);

   X : S := 5;
   Y : R2 := (C => 6);
begin
   P1;
   P2;
   P3;
   P5;
   I.Run;
   begin
      X := 7;
      Put_Line ("FAIL X");
   exception
      when Assertion_Error => null;
   end;
   begin
      Y.C := 8;
      Put_Line ("FAIL Y");
   exception
      when Assertion_Error => null;
   end;

   --  Null satisfies the predicates

   Y.C := null;
   Y := (C => null);
   Y.C := 6;
   Put_Line (Integer'Image (X) & Integer'Image (Y.C));
end Opt_Pred_Component;

--  TEST: run -gnatX0 -gnata -gnatws
--  OUTPUT:  5 6
--  OUTPUT:  5 6
--  TEST: run -gnatX0 -gnata -gnatws -O2 -gnatn
--  OUTPUT:  5 6
--  OUTPUT:  5 6
--  TEST: run -gnatX0 -gnata -gnatws -gnatVa
--  OUTPUT:  5 6
--  OUTPUT:  5 6
