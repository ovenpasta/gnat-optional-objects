--  In a generic unit, the predicate of an optional record or array subtype
--  uses the value of the current instance (component, attribute, indexing,
--  slice), and the template declares objects of the subtype

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;

procedure Opt_Gen_Pred_Box is
   type Rec is record
      K : Integer;
      Q : String (1 .. 2);
   end record;
   type Vec is array (1 .. 3) of Integer;
   subtype Opt_Rec is null or Rec;
   subtype Opt_Str is null or String;
   subtype Opt_Vec is null or Vec;

   Bad : Natural := 0;
   Tot : Natural := 0;

   generic
      type Opt is private;
      Good, Wrong : Opt;
      with procedure Assign (X : Opt);
   procedure Try (Id : Integer);

   procedure Try (Id : Integer) is
   begin
      Tot := Tot + 1;
      Assign (Good);

      begin
         Assign (Wrong);
         Bad := Bad + 1;
         Put_Line ("not raised:" & Id'Image);
      exception
         when Assertion_Error => null;
      end;
   end Try;

   generic
   package Gen is
      subtype R1 is Opt_Rec with Dynamic_Predicate => R1.K > 3;
      subtype R2 is Opt_Rec with
        Dynamic_Predicate => R2 /= null and then R2.Q (1) = 'a';
      subtype S1 is Opt_Str with Dynamic_Predicate => S1'Length > 2;
      subtype S2 is Opt_Str with
        Dynamic_Predicate => S2 (S2'First .. 2) = "ab";
      subtype V1 is Opt_Vec with
        Dynamic_Predicate => (for all I in V1'Range => V1 (I) > 0);
      subtype S3 is Opt_Str;
      pragma Predicate (S3, S3'Last = 3);

      XR1 : R1;
      XR2 : R2;
      XS1 : S1;
      XS2 : S2;
      XV1 : V1;
      XS3 : S3;
      procedure Run;
   end Gen;

   package body Gen is
      procedure P1 (X : Rec) is begin XR1 := X; end P1;
      procedure P2 (X : Rec) is begin XR2 := X; end P2;
      procedure P3 (X : Vec) is begin XV1 := X; end P3;

      procedure T1 is new Try (Rec, (4, "xx"), (3, "xx"), P1);
      procedure T2 is new Try (Rec, (0, "ab"), (0, "xb"), P2);
      procedure T3 is new Try (Vec, (1, 2, 3), (1, 0, 3), P3);

      subtype Str is String (1 .. 3);
      procedure P4 (X : Str) is
         Y : S2;
      begin
         Y := X;
         XS2 := Y;
      end P4;
      procedure T4 is new Try (Str, "abc", "bbc", P4);

      procedure P5 (X : Integer) is
      begin
         XS1 := (1 .. X => 'x');
      end P5;
      procedure T5 is new Try (Integer, 3, 2, P5);

      procedure P6 (X : Integer) is
      begin
         XS3 := (1 .. X => 'x');
      end P6;
      procedure T6 is new Try (Integer, 3, 4, P6);

      procedure Run is
      begin
         T1 (1);
         T2 (2);
         T3 (3);
         T4 (4);
         T5 (5);
         T6 (6);
         XR1 := null;
         XS1 := null;
         XV1 := null;
      end Run;
   end Gen;

   generic
   procedure Gen_Proc;

   procedure Gen_Proc is
      subtype R is Opt_Rec with Dynamic_Predicate => R.K > 3;
      Y : R;
      procedure P (X : Rec) is begin Y := X; end P;
      procedure T is new Try (Rec, (4, "xx"), (3, "xx"), P);
   begin
      T (11);
   end Gen_Proc;

   package Inst is new Gen;
   procedure Proc is new Gen_Proc;
begin
   Inst.Run;
   Proc;
   Put_Line (Bad'Image & " of" & Tot'Image);
end Opt_Gen_Pred_Box;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  0 of 7
--  VALGRIND
--  TEST: run -gnatX0 -gnata -O2
--  OUTPUT:  0 of 7
