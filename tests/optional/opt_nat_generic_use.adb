--  Generic units that use optional objects declared outside of them: a
--  generic procedure and a generic package, instantiated at library level
--  and locally, in the unit of the generic and in another unit, reading,
--  writing, assigning and comparing parts of a global optional object and
--  of optional objects passed as parameters (review 4, item 7: the names
--  of global optional objects used as prefixes in a generic body were lost
--  in instances, "X" is undefined).

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Gen_Use; use Opt_Gen_Use;
with Opt_Gen_Use_Bump;
with Opt_Gen_Use_Ops;

procedure Opt_Nat_Generic_Use is
   type Cell is record
      Data : Integer := 0;
      Vals : String (1 .. 4) := "abcd";
      Left : null or Cell;
   end record;

   type Arr is array (Positive range <>) of Integer;

   X : null or Cell;
   A : null or Arr;

   function Mk (D : Integer) return Cell is (Data => D, others => <>);

   generic
   procedure Gen_Proc;

   procedure Gen_Proc is
   begin
      X.Left.Data := 3;
      X.Data := X.Left.Data + 1;
      X.Vals (2 .. 3) := "XY";
      Put_Line ("Gen_Proc:" & X.Data'Image & X.Left.Data'Image & " " & X.Vals
                & X.Vals'Length'Image & " " & X.Left.Vals (X.Vals'First));
      X.Left.Left := X.Left;
      if X.Left.Left /= null and then X.Left.Left.Data = 3 then
         Put_Line ("Gen_Proc: copied");
      end if;
      X.Left := null;
      Put_Line ("Gen_Proc: " & Boolean'Image (X.Left = null));
   end Gen_Proc;

   generic
      K : Integer;
   package Gen_Pkg is
      V : Integer := X.Data + K;
      function Get return Integer is (X.Left.Data);
      procedure Put (C : in out Cell);
   end Gen_Pkg;

   package body Gen_Pkg is
      procedure Put (C : in out Cell) is
      begin
         C.Left := X;
         X.Left := (Data => K, Vals => "gpgp", Left => null);
         C.Data := C.Left.Data + Get;
      end Put;
   begin
      X.Data := X.Data + 1;
   end Gen_Pkg;

   --  Conversions between an optional object and a value of its designated
   --  type, indexing, slices and attributes of a global optional array

   generic
   procedure Gen_Conv;

   procedure Gen_Conv is
      Y : Cell := X;
   begin
      Y.Data := Y.Data + 1;
      X := Y;
      X.Left := Mk (5);
      A (2) := A'Length + A (A'First);
      A (1 .. 2) := A (2 .. 3);
      for J in A'Range loop
         A (J) := A (J) * 2;
      end loop;
      Put_Line ("Gen_Conv:" & Y.Data'Image & X.Data'Image & X.Left.Data'Image
                & A (1)'Image & A (2)'Image & A (3)'Image
                & Boolean'Image (A = null));
      A := (7, 8);
      Put_Line ("Gen_Conv:" & A'Last'Image);
   end Gen_Conv;

   procedure I1 is new Gen_Proc;
   procedure I3 is new Gen_Conv;
   C : Cell;
begin
   X := Cell'(Data => 1, Vals => "1234",
              Left => Cell'(Data => 2, Vals => "5678", Left => null));
   I1;

   declare
      procedure I2 is new Gen_Proc;
      package P5 is new Gen_Pkg (5);
   begin
      X.Left := Cell'(Data => 7, Vals => "abcd", Left => null);
      I2;
      X.Left := Cell'(Data => 8, Vals => "efgh", Left => null);
      P5.Put (C);
      Put_Line ("Gen_Pkg:" & P5.V'Image & C.Data'Image & C.Left.Left.Data'Image
                & P5.Get'Image & " " & X.Left.Vals);
   end;

   X := Mk (1);
   A := Arr'(10, 20, 30);
   I3;

   --  Generics declared in another unit

   G := Node'(Data => 1, Name => "glo",
              Left => Node'(Data => 2, Name => "lft", Left => null));
   Local_Instances;

   declare
      procedure Bump_4 is new Opt_Gen_Use.Bump (4);
      package Ops_5 is new Opt_Gen_Use.Ops (5);
      O : Opt_Node := Node'(Data => 20, Name => "obj", Left => null);
   begin
      Bump_4 (O);
      Opt_Gen_Use_Bump (O);
      Bump_1 (O);
      Put_Line ("bump:" & O.Data'Image & " " & O.Name & G.Data'Image
                & G.Left.Data'Image & G.Left.Left.Data'Image & " "
                & G.Left.Left.Name);
      Ops_5.Graft (O);
      Opt_Gen_Use_Ops.Graft (O.Left);
      Put_Line ("ops:" & Ops_5.Snapshot'Image & Opt_Gen_Use_Ops.Snapshot'Image
                & Ops_5.Depth (O)'Image & " " & O.Left.Left.Left.Name
                & G.Left.Data'Image & " "
                & Boolean'Image (Ops_5.Same (O.Left.Left))
                & " " & Boolean'Image (Opt_Gen_Use_Ops.Same (G)));
   end;

   X := null;
   A := null;
   G := null;
end Opt_Nat_Generic_Use;

--  TEST: run -gnatX0
--  WITH: support/opt_gen_use.ads support/opt_gen_use.adb
--  WITH: support/opt_gen_use_bump.ads support/opt_gen_use_ops.ads
--  VALGRIND
--  OUTPUT: Gen_Proc: 4 3 1XY4 4 5
--  OUTPUT: Gen_Proc: copied
--  OUTPUT: Gen_Proc: TRUE
--  OUTPUT: Gen_Proc: 4 3 1XY4 4 a
--  OUTPUT: Gen_Proc: copied
--  OUTPUT: Gen_Proc: TRUE
--  OUTPUT: Gen_Pkg: 9 9 8 5 gpgp
--  OUTPUT: Gen_Conv: 2 2 5 26 60 60FALSE
--  OUTPUT: Gen_Conv: 2
--  OUTPUT: local: 12 Xoc 4 4 3 lft 4 3 ops FALSE
--  OUTPUT: bump: 125 Xbj 125 108 125 Xbj
--  OUTPUT: ops: 17-1 5 ops 1000 FALSE TRUE

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_gen_use.ads support/opt_gen_use.adb
--  WITH: support/opt_gen_use_bump.ads support/opt_gen_use_ops.ads
--  VALGRIND
--  OUTPUT: Gen_Proc: 4 3 1XY4 4 5
--  OUTPUT: Gen_Proc: copied
--  OUTPUT: Gen_Proc: TRUE
--  OUTPUT: Gen_Proc: 4 3 1XY4 4 a
--  OUTPUT: Gen_Proc: copied
--  OUTPUT: Gen_Proc: TRUE
--  OUTPUT: Gen_Pkg: 9 9 8 5 gpgp
--  OUTPUT: Gen_Conv: 2 2 5 26 60 60FALSE
--  OUTPUT: Gen_Conv: 2
--  OUTPUT: local: 12 Xoc 4 4 3 lft 4 3 ops FALSE
--  OUTPUT: bump: 125 Xbj 125 108 125 Xbj
--  OUTPUT: ops: 17-1 5 ops 1000 FALSE TRUE
