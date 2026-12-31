--  The predicate of a subtype of null or T, T being a record type, is checked
--  by assignments, before the target is changed. T has a controlled part.

with Ada.Assertions;   use Ada.Assertions;
with Ada.Finalization;
with Ada.Text_IO;      use Ada.Text_IO;
procedure Opt_Pred_Assign is
   pragma Assertion_Policy (Check);

   package P is
      type C is new Ada.Finalization.Controlled with record
         K : Integer := 0;
      end record;
      overriding procedure Adjust (X : in out C);
      overriding procedure Finalize (X : in out C);

      type T is record
         K : Integer := 0;
         D : C;
      end record;
      subtype O is null or T;

      Evals : Natural := 0;
      function Ok (X : O) return Boolean;

      subtype S is O with Dynamic_Predicate => Ok (S);

      function Mk (I : Integer) return T;
      function Mk_O (I : Integer) return O;
   end P;

   package body P is
      procedure Adjust (X : in out C) is null;
      procedure Finalize (X : in out C) is null;

      function Ok (X : O) return Boolean is
      begin
         Evals := Evals + 1;
         return X = null or else X.K not in 7 | 107;
      end Ok;

      function Mk (I : Integer) return T is
      begin
         return R : T do
            R.K := I;
         end return;
      end Mk;

      function Mk_O (I : Integer) return O is (Mk (I));
   end P;
   use P;

   type R is record
      F : S := Mk (1);
   end record;
   type A is array (1 .. 3) of S;
   type RO is record
      F : O;
   end record;

   Yes  : Boolean := True;
   Bad  : T := Mk (7);
   Bado : O := Mk (7);
   Rb   : RO := (F => Mk (7));
   X    : S := Mk (1);
   Rr   : R;
   Aa   : A := (others => Mk (1));

   Calls : Natural := 0;

   function Id (I : Integer) return Integer is
   begin
      Calls := Calls + 1;
      return I;
   end Id;

   function Unchanged return Boolean is
     (X.K = 1 and then Rr.F.K = 1
       and then (for all E of Aa => E /= null and then E.K = 1));

   procedure Set (Z : in out S; V : O) is
   begin
      Z := V;
   end Set;

   generic
      Name : String;
      with procedure Act;
      with function Unchanged return Boolean;
   procedure Must_Fail;
   --  Act must fail the predicate check, and have no other effect

   procedure Must_Fail is
   begin
      Act;
      Put_Line ("FAIL " & Name & " not checked");
   exception
      when Assertion_Error =>
         if not Unchanged then
            Put_Line ("FAIL " & Name & " changed the target");
         end if;
   end Must_Fail;

   procedure A1 is
   begin
      X := Bad;
   end A1;
   procedure T1 is new Must_Fail ("A1", A1, Unchanged);

   procedure A2 is
   begin
      X := Bado;
   end A2;
   procedure T2 is new Must_Fail ("A2", A2, Unchanged);

   procedure A3 is
   begin
      X := Mk (7);
   end A3;
   procedure T3 is new Must_Fail ("A3", A3, Unchanged);

   procedure A4 is
   begin
      X := Mk_O (7);
   end A4;
   procedure T4 is new Must_Fail ("A4", A4, Unchanged);

   procedure A5 is
   begin
      X := (7, D => <>);
   end A5;
   procedure T5 is new Must_Fail ("A5", A5, Unchanged);

   procedure A6 is
   begin
      X := T'(7, D => <>);
   end A6;
   procedure T6 is new Must_Fail ("A6", A6, Unchanged);

   procedure A7 is
   begin
      X := (if Yes then Bad else Mk (1));
   end A7;
   procedure T7 is new Must_Fail ("A7", A7, Unchanged);

   procedure A8 is
   begin
      X := (if Yes then Bado else null);
   end A8;
   procedure T8 is new Must_Fail ("A8", A8, Unchanged);

   procedure A9 is
   begin
      X := (case Yes is when True => Mk_O (7), when False => Bado);
   end A9;
   procedure T9 is new Must_Fail ("A9", A9, Unchanged);

   procedure A10 is
   begin
      X := Rb.F;
   end A10;
   procedure T10 is new Must_Fail ("A10", A10, Unchanged);

   procedure A11 is
   begin
      X := (Bad with delta K => 107);
   end A11;
   procedure T11 is new Must_Fail ("A11", A11, Unchanged);

   procedure A12 is
   begin
      X := (@ with delta K => 7);
   end A12;
   procedure T12 is new Must_Fail ("A12", A12, Unchanged);

   procedure A13 is
   begin
      X := S'(Bado);
   end A13;
   procedure T13 is new Must_Fail ("A13", A13, Unchanged);

   procedure A14 is
   begin
      X := S (Bado);
   end A14;
   procedure T14 is new Must_Fail ("A14", A14, Unchanged);

   procedure A15 is
   begin
      X := T (Bad);
   end A15;
   procedure T15 is new Must_Fail ("A15", A15, Unchanged);

   procedure A16 is
   begin
      Rr.F := Bad;
   end A16;
   procedure T16 is new Must_Fail ("A16", A16, Unchanged);

   procedure A17 is
   begin
      Rr.F := Bado;
   end A17;
   procedure T17 is new Must_Fail ("A17", A17, Unchanged);

   procedure A18 is
   begin
      Rr := (F => Bado);
   end A18;
   procedure T18 is new Must_Fail ("A18", A18, Unchanged);

   procedure A19 is
   begin
      Rr := (Rr with delta F => Bado);
   end A19;
   procedure T19 is new Must_Fail ("A19", A19, Unchanged);

   procedure A20 is
   begin
      Aa (Id (2)) := Bad;
   end A20;
   procedure T20 is new Must_Fail ("A20", A20, Unchanged);

   procedure A21 is
   begin
      Aa (Id (2)) := Bado;
   end A21;
   procedure T21 is new Must_Fail ("A21", A21, Unchanged);

   procedure A22 is
   begin
      Aa (Id (2)) := (@ with delta K => 7);
   end A22;
   procedure T22 is new Must_Fail ("A22", A22, Unchanged);

   procedure A23 is
   begin
      Aa := (others => Bado);
   end A23;
   procedure T23 is new Must_Fail ("A23", A23, Unchanged);

   procedure A24 is
   begin
      Aa := (1 .. 3 => Mk (7));
   end A24;
   procedure T24 is new Must_Fail ("A24", A24, Unchanged);

   procedure A25 is
   begin
      Aa := (others => (7, D => <>));
   end A25;
   procedure T25 is new Must_Fail ("A25", A25, Unchanged);

   procedure A26 is
   begin
      Aa (1 .. 2) := (others => Bad);
   end A26;
   procedure T26 is new Must_Fail ("A26", A26, Unchanged);

   procedure A27 is
   begin
      Aa := (Aa with delta 2 => Bado);
   end A27;
   procedure T27 is new Must_Fail ("A27", A27, Unchanged);

   procedure A28 is
   begin
      Set (X, Bado);
   end A28;
   procedure T28 is new Must_Fail ("A28", A28, Unchanged);

   procedure A29 is
      V : S renames X;
   begin
      V := Bado;
   end A29;
   procedure T29 is new Must_Fail ("A29", A29, Unchanged);

   procedure A30 is
      V : O renames X;
   begin
      V := Bado;
   end A30;
   procedure T30 is new Must_Fail ("A30", A30, Unchanged);

   procedure A31 is
      function F return S is
      begin
         return V : S do
            V := Bado;
         end return;
      end F;
      Z : O;
   begin
      Z := F;
   end A31;
   procedure T31 is new Must_Fail ("A31", A31, Unchanged);

   procedure A32 is
      M : O := Mk (7);
   begin
      X := M'Move;
   end A32;
   procedure T32 is new Must_Fail ("A32", A32, Unchanged);

begin
   T1;
   T2;
   T3;
   T4;
   T5;
   T6;
   T7;
   T8;
   T9;
   T10;
   T11;
   T12;
   T13;
   T14;
   T15;
   T16;
   T17;
   T18;
   T19;
   T20;
   T21;
   T22;
   T23;
   T24;
   T25;
   T26;
   T27;
   T28;
   T29;
   T30;
   T31;
   T32;

   --  The predicate and the source are evaluated once

   Evals := 0;
   Calls := 0;
   Aa (Id (2)) := Mk (Id (3));
   X := Bado'Move;
   Put_Line ("FAIL moved");
exception
   when Assertion_Error =>
      Put_Line ("evaluations" & Evals'Image & Calls'Image);

      --  A value made invalid by the assignment of a component

      X.K := 7;
      begin
         X := X;
         Put_Line ("FAIL self");
      exception
         when Assertion_Error => Put_Line ("self assignment");
      end;
      X := null;
      X := Mk (2);
      Put_Line (X.K'Image & Aa (2).K'Image);
end Opt_Pred_Assign;

--  TEST: run -gnatX0 -gnatws
--  VALGRIND
--  OUTPUT: evaluations 2 2
--  OUTPUT: self assignment
--  OUTPUT:  2 3
--  TEST: run -gnatX0 -gnatws -O2 -gnatVa
--  VALGRIND
--  OUTPUT: evaluations 2 2
--  OUTPUT: self assignment
--  OUTPUT:  2 3
