--  Target names with a call in the source (review 11, item 2; 191 of the
--  253 verifier rejections of the gate at e5103daf8 were
--  X.R.Ov.K := (@ + F (Y)) mod 9 with R a variant component). The target,
--  of an elementary type, goes through optional objects: its target names
--  are replaced by copies of the target (Replace_Optional_Target_Names),
--  so the statement is processed as X.R.Ov.K := (X.R.Ov.K + F (Y)) mod 9:
--  the source first, then the target afresh with its checks. Index
--  expressions that are not static or constant are evaluated once, first
--  (G.V (Idx): Count 1). Modes of F: 0 nothing, 1 G := null, 2 G replaced,
--  3 G.R changes its variant, 4 G.R.Ov := null, 5 G.R.Ov replaced,
--  6 G.V := null. Expected: Program_Error (a pinned read of the target)
--  or Constraint_Error (a check of the target made again after F), or the
--  assignment to the new value when no reference to the old one is held
--  across F; never an invalid access (ASan, valgrind).
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Target_Name_Call is
   type Leaf is record
      K : Integer := 0;
   end record;
   subtype OLeaf is null or Leaf;
   type Vec is array (Positive range <>) of Integer;
   type Kind is (KA, KB);
   type VRec (D : Kind := KA) is record
      K : Integer := 0;
      case D is
         when KA => Ov : OLeaf;
         when KB => Vv : null or Vec;
      end case;
   end record;
   type Holder is record
      R : VRec;
      V : null or Vec;
   end record;
   G : null or Holder;
   Mode : Integer := 0;
   function F (I : Integer) return Integer is
   begin
      case Mode is
         when 1 => G := null;
         when 2 => G := Holder'(R => (D => KA, K => 9, Ov => Leaf'(K => 40)),
                                V => Vec'(1 .. 1 => 5));
         when 3 => G.R := (D => KB, K => 2, Vv => null);
         when 4 => G.R.Ov := null;
         when 5 => G.R.Ov := Leaf'(K => 70);
         when 6 => G.V := null;
         when others => null;
      end case;
      return I;
   end F;
   Count : Integer := 0;
   function Idx return Positive is
   begin
      Count := Count + 1;
      return 2;
   end Idx;
   procedure Reset is
   begin
      G := Holder'(R => (D => KA, K => 1, Ov => Leaf'(K => 3)),
                   V => Vec'(1 => 10, 2 => 20, 3 => 30));
   end Reset;
   procedure Show (Tag : String) is
   begin
      if G = null then
         Put_Line (Tag & " G null");
      elsif G.R.D = KA and then G.R.Ov /= null then
         Put_Line (Tag & G.R.Ov.K'Image & (if G.V /= null then G.V'Length'Image else " -"));
      else
         Put_Line (Tag & " other");
      end if;
   end Show;
begin
   for M in 0 .. 6 loop
      Mode := M;
      Reset;
      begin
         G.R.Ov.K := (@ + F (2)) mod 9;
         Show ("var" & M'Image);
      exception
         when E : others => Put_Line ("var" & M'Image & " " & Exception_Name (E) & ": " & Exception_Message (E));
      end;
      Reset;
      begin
         G.V (2) := @ + F (1);
         Show ("vec" & M'Image);
      exception
         when E : others => Put_Line ("vec" & M'Image & " " & Exception_Name (E) & ": " & Exception_Message (E));
      end;
      Reset;
      Count := 0;
      begin
         G.V (Idx) := @ + F (1);
         Show ("idx" & M'Image & Count'Image);
      exception
         when E : others => Put_Line ("idx" & M'Image & " " & Exception_Name (E) & ": " & Exception_Message (E));
      end;
   end loop;
end Opt_Target_Name_Call;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: var 0 5 3
--  OUTPUT: vec 0 3 3
--  OUTPUT: idx 0 1 3 3
--  OUTPUT: var 1 PROGRAM_ERROR: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: vec 1 CONSTRAINT_ERROR: opt_target_name_call.adb:84 access check failed
--  OUTPUT: idx 1 CONSTRAINT_ERROR: opt_target_name_call.adb:92 access check failed
--  OUTPUT: var 2 PROGRAM_ERROR: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: vec 2 CONSTRAINT_ERROR: opt_target_name_call.adb:84 index check failed
--  OUTPUT: idx 2 CONSTRAINT_ERROR: opt_target_name_call.adb:92 index check failed
--  OUTPUT: var 3 CONSTRAINT_ERROR: opt_target_name_call.adb:77 discriminant check failed
--  OUTPUT: vec 3 other
--  OUTPUT: idx 3 1 other
--  OUTPUT: var 4 CONSTRAINT_ERROR: opt_target_name_call.adb:77 access check failed
--  OUTPUT: vec 4 other
--  OUTPUT: idx 4 1 other
--  OUTPUT: var 5 5 3
--  OUTPUT: vec 5 70 3
--  OUTPUT: idx 5 1 70 3
--  OUTPUT: var 6 5 -
--  OUTPUT: vec 6 CONSTRAINT_ERROR: opt_target_name_call.adb:84 access check failed
--  OUTPUT: idx 6 CONSTRAINT_ERROR: opt_target_name_call.adb:92 access check failed
--  TEST: run -gnatX0 -O2
--  OUTPUT: var 0 5 3
--  OUTPUT: vec 0 3 3
--  OUTPUT: idx 0 1 3 3
--  OUTPUT: var 1 PROGRAM_ERROR: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: vec 1 CONSTRAINT_ERROR: opt_target_name_call.adb:84 access check failed
--  OUTPUT: idx 1 CONSTRAINT_ERROR: opt_target_name_call.adb:92 access check failed
--  OUTPUT: var 2 PROGRAM_ERROR: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: vec 2 CONSTRAINT_ERROR: opt_target_name_call.adb:84 index check failed
--  OUTPUT: idx 2 CONSTRAINT_ERROR: opt_target_name_call.adb:92 index check failed
--  OUTPUT: var 3 CONSTRAINT_ERROR: opt_target_name_call.adb:77 discriminant check failed
--  OUTPUT: vec 3 other
--  OUTPUT: idx 3 1 other
--  OUTPUT: var 4 CONSTRAINT_ERROR: opt_target_name_call.adb:77 access check failed
--  OUTPUT: vec 4 other
--  OUTPUT: idx 4 1 other
--  OUTPUT: var 5 5 3
--  OUTPUT: vec 5 70 3
--  OUTPUT: idx 5 1 70 3
--  OUTPUT: var 6 5 -
--  OUTPUT: vec 6 CONSTRAINT_ERROR: opt_target_name_call.adb:84 access check failed
--  OUTPUT: idx 6 CONSTRAINT_ERROR: opt_target_name_call.adb:92 access check failed
--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT-LINE: rejected: 0
