--  The predicate of a subtype of null or T, T being a record type, is checked
--  for a value that is the default expression of a component, and satisfied by
--  null (3.2.4(29.2))

with Ada.Assertions;   use Ada.Assertions;
with Ada.Finalization;
with Ada.Text_IO;      use Ada.Text_IO;
procedure Opt_Pred_Default is
   pragma Assertion_Policy (Check);

   type T is record
      K : Integer;
   end record;
   subtype O is null or T;
   subtype S is O with Dynamic_Predicate => S.K /= 7;

   function F (I : Integer) return T is ((K => I));

   Seven : Integer := 7;
   Bad   : T := (K => 7);
   Good  : T := (K => 1);

   type R is record
      F : S;
   end record;
   type A is array (1 .. 2) of S;

   function Unchanged return Boolean is (True);

   type G1 is record
      C1 : S := (if Seven = 7 then Good else Bad);
      C2 : A := (others => Good);
      C3 : R := (if Seven = 7 then (F => Good) else (F => Bad));
      C4 : A := (if Seven = 7 then (Good, Good) else (others => Bad));
      C5 : S := F (2);
   end record;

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

   generic
      Name : String;
      with procedure Act;
      with function Unchanged return Boolean;
   procedure Must_Pass;

   procedure Must_Pass is
   begin
      Act;
   exception
      when Assertion_Error => Put_Line ("FAIL " & Name & " raised");
   end Must_Pass;

   procedure A1 is
      type D is record
         H : S := Good;
         G : S := Bad;
      end record;
      Z : D;
   begin
      null;
   end A1;
   procedure T1 is new Must_Fail ("A1", A1, Unchanged);

   procedure A2 is
      type D is record
         H : S := Good;
         G : S := (K => 7);
      end record;
      Z : D;
   begin
      null;
   end A2;
   procedure T2 is new Must_Fail ("A2", A2, Unchanged);

   procedure A3 is
      type D is record
         H : S := Good;
         G : S := T'(K => Seven);
      end record;
      Z : D;
   begin
      null;
   end A3;
   procedure T3 is new Must_Fail ("A3", A3, Unchanged);

   procedure A4 is
      type D is record
         H : S := Good;
         G : S := F (7);
      end record;
      Z : D;
   begin
      null;
   end A4;
   procedure T4 is new Must_Fail ("A4", A4, Unchanged);

   procedure A5 is
      type D is record
         H : S := Good;
         G : S := null;
      end record;
      Z : D;
   begin
      null;
   end A5;
   procedure T5 is new Must_Pass ("A5", A5, Unchanged);

   procedure A6 is
      type D is record
         H : S := Good;
         G : S := (if Seven = 7 then Bad else Good);
      end record;
      Z : D;
   begin
      null;
   end A6;
   procedure T6 is new Must_Fail ("A6", A6, Unchanged);

   procedure A7 is
      type D is record
         H : S := Good;
         G : R := (F => (K => 7));
      end record;
      Z : D;
   begin
      null;
   end A7;
   procedure T7 is new Must_Fail ("A7", A7, Unchanged);

   procedure A8 is
      type D is record
         H : S := Good;
         G : R := (F => null);
      end record;
      Z : D;
   begin
      null;
   end A8;
   procedure T8 is new Must_Pass ("A8", A8, Unchanged);

   procedure A9 is
      type D is record
         H : S := Good;
         G : R := (F => F (7));
      end record;
      Z : D;
   begin
      null;
   end A9;
   procedure T9 is new Must_Fail ("A9", A9, Unchanged);

   procedure A10 is
      type D is record
         H : S := Good;
         G : R := (if Seven = 7 then (F => Bad) else (F => Good));
      end record;
      Z : D;
   begin
      null;
   end A10;
   procedure T10 is new Must_Fail ("A10", A10, Unchanged);

   procedure A11 is
      type D is record
         H : S := Good;
         G : A := (others => (K => 7));
      end record;
      Z : D;
   begin
      null;
   end A11;
   procedure T11 is new Must_Fail ("A11", A11, Unchanged);

   procedure A12 is
      type D is record
         H : S := Good;
         G : A := (others => null);
      end record;
      Z : D;
   begin
      null;
   end A12;
   procedure T12 is new Must_Pass ("A12", A12, Unchanged);

   procedure A13 is
      type D is record
         H : S := Good;
         G : A := (1 .. 2 => Bad);
      end record;
      Z : D;
   begin
      null;
   end A13;
   procedure T13 is new Must_Fail ("A13", A13, Unchanged);

   procedure A14 is
      type D is new Ada.Finalization.Controlled with record
         G : S := Bad;
      end record;
      Z : D;
   begin
      null;
   end A14;
   procedure T14 is new Must_Fail ("A14", A14, Unchanged);

   procedure A15 is
      type D is tagged record
         G : S := Bad;
      end record;
      Z : array (1 .. 2) of D;
   begin
      null;
   end A15;
   procedure T15 is new Must_Fail ("A15", A15, Unchanged);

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

   declare
      Z : array (1 .. 2) of G1;
   begin
      Put_Line (Z (1).C1.K'Image & Z (1).C2 (2).K'Image & Z (2).C3.F.K'Image
                & Z (1).C4 (1).K'Image & Z (2).C5.K'Image);
   end;
end Opt_Pred_Default;

--  TEST: run -gnatX0 -gnatws
--  VALGRIND
--  OUTPUT:  1 1 1 1 2
--  TEST: run -gnatX0 -gnatws -O2 -gnatVa
--  VALGRIND
--  OUTPUT:  1 1 1 1 2
