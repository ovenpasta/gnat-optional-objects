--  Null satisfies every predicate (3.2.4(29.2)), also one that is written to
--  exclude it, when it is assigned to an object or a component of an optional
--  subtype whose values are records. The front end warns about such predicates

with Ada.Assertions;   use Ada.Assertions;
with Ada.Text_IO;      use Ada.Text_IO;
procedure Opt_Pred_Assign_Null is
   pragma Assertion_Policy (Check);

   type T is record
      K : Integer;
   end record;
   subtype O is null or T;
   subtype S is O with Dynamic_Predicate => S /= null and then S.K /= 7;

   function Mk return O is (T'(K => 1));
   function Nul return O is (null);

   type R is record
      F : S := Mk;
   end record;
   type A is array (1 .. 3) of S;
   type M is array (1 .. 2, 1 .. 2) of S;

   Yes : Boolean := True;
   Nn  : O := null;
   X   : S := Mk;
   Rr  : R;
   Aa  : A := (others => Mk);

   function Assigned return Boolean is
     (X = null or else Rr.F = null
       or else (for some E of Aa => E = null));
   --  True if null has been assigned to a part of one of the variables

   generic
      Name : String;
      with procedure Act;
      with function Assigned return Boolean;
   procedure Must_Pass;
   --  Act must assign null, without a failure of the predicate

   procedure Must_Pass is
   begin
      Act;

      if not Assigned then
         Put_Line ("FAIL " & Name & " did not assign null");
      end if;

      X  := Mk;
      Rr := (F => Mk);
      Aa := (others => Mk);
   exception
      when Assertion_Error => Put_Line ("FAIL " & Name & " raised");
   end Must_Pass;

   procedure A1 is
   begin
      X := null;
   end A1;
   procedure T1 is new Must_Pass ("A1", A1, Assigned);

   procedure A2 is
   begin
      X := Nn;
   end A2;
   procedure T2 is new Must_Pass ("A2", A2, Assigned);

   procedure A3 is
   begin
      X := Nul;
   end A3;
   procedure T3 is new Must_Pass ("A3", A3, Assigned);

   procedure A4 is
   begin
      X := (if Yes then null else Mk);
   end A4;
   procedure T4 is new Must_Pass ("A4", A4, Assigned);

   procedure A5 is
   begin
      X := O'(null);
   end A5;
   procedure T5 is new Must_Pass ("A5", A5, Assigned);

   procedure A6 is
   begin
      Rr.F := null;
   end A6;
   procedure T6 is new Must_Pass ("A6", A6, Assigned);

   procedure A7 is
   begin
      Rr := (F => null);
   end A7;
   procedure T7 is new Must_Pass ("A7", A7, Assigned);

   procedure A8 is
   begin
      Rr := (Rr with delta F => null);
   end A8;
   procedure T8 is new Must_Pass ("A8", A8, Assigned);

   procedure A9 is
   begin
      Aa (2) := null;
   end A9;
   procedure T9 is new Must_Pass ("A9", A9, Assigned);

   procedure A10 is
   begin
      Aa := (others => null);
   end A10;
   procedure T10 is new Must_Pass ("A10", A10, Assigned);

   procedure A11 is
   begin
      Aa (1 .. 2) := (others => null);
   end A11;
   procedure T11 is new Must_Pass ("A11", A11, Assigned);

   procedure A12 is
   begin
      Aa := [for I in 1 .. 3 => null];
   end A12;
   procedure T12 is new Must_Pass ("A12", A12, Assigned);

   procedure A13 is
   begin
      Aa := (Aa with delta 2 => null);
   end A13;
   procedure T13 is new Must_Pass ("A13", A13, Assigned);

   --  The object that gets null is local

   function Local return Boolean is (True);

   procedure A14 is
      Z : A := (1 .. 3 => null);
   begin
      null;
   end A14;
   procedure T14 is new Must_Pass ("A14", A14, Local);

   procedure A15 is
      Z : M := (others => (others => null));
   begin
      null;
   end A15;
   procedure T15 is new Must_Pass ("A15", A15, Local);

   procedure A16 is
      type D is record
         F : S := null;
      end record;
      Z : D;
   begin
      null;
   end A16;
   procedure T16 is new Must_Pass ("A16", A16, Local);

   procedure A17 is
      type D is record
         F : A := (others => null);
      end record;
      Z : D;
   begin
      null;
   end A17;
   procedure T17 is new Must_Pass ("A17", A17, Local);

   --  Other predicates written to exclude null, and some that are not

   subtype OI is null or Integer;
   subtype W1 is OI with Predicate => not (W1 = null);
   subtype W2 is OI with Predicate => W2 not in null;
   subtype W3 is OI with Predicate => W3 > 1 and W3 /= null;
   subtype W4 is OI;
   pragma Predicate (W4, null /= W4);
   subtype N1 is OI with Predicate => N1 = null or else N1 > 1;
   subtype N2 is OI with Predicate => (if N2 /= null then N2 > 1);
   subtype N3 is OI with Predicate => N3 in null | 3;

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
   Put_Line ("done");
end Opt_Pred_Assign_Null;

--  TEST: run -gnatX0 -gnatws
--  VALGRIND
--  OUTPUT: done
--  TEST: run -gnatX0 -gnatws -O2 -gnatVa
--  VALGRIND
--  OUTPUT: done
--  TEST: compile -gnatX0
--  EXPECT: opt_pred_assign_null.adb:14:47: warning: predicate is not applied to null
--  EXPECT: opt_pred_assign_null.adb:14:47: warning: use "not null" or a subtype without null to exclude it
--  EXPECT: opt_pred_assign_null.adb:177:39: warning: predicate is not applied to null
--  EXPECT: opt_pred_assign_null.adb:177:39: warning: use "not null" or a subtype without null to exclude it
--  EXPECT: opt_pred_assign_null.adb:178:42: warning: predicate is not applied to null
--  EXPECT: opt_pred_assign_null.adb:178:42: warning: use "not null" or a subtype without null to exclude it
--  EXPECT: opt_pred_assign_null.adb:179:53: warning: predicate is not applied to null
--  EXPECT: opt_pred_assign_null.adb:179:53: warning: use "not null" or a subtype without null to exclude it
--  EXPECT: opt_pred_assign_null.adb:181:31: warning: predicate is not applied to null
--  EXPECT: opt_pred_assign_null.adb:181:31: warning: use "not null" or a subtype without null to exclude it
--  NOT-EXPECT: opt_pred_assign_null.adb:182:
--  NOT-EXPECT: opt_pred_assign_null.adb:183:
--  NOT-EXPECT: opt_pred_assign_null.adb:184:
