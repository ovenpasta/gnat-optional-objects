--  Corpus 2 (tools/review7/c/src/d45_interfere.adb, ported, unit renamed): built
--  with the interference check on and with -gnatp, at -O0 and -O2; the
--  same output is expected in every variant unless noted at the end.

--  INTENTIONALLY INTERFERING program (expected: Program_Error "optional
--  object is in use" in every case with the check on; with -gnatp the
--  behaviour is erroneous, outputs may differ). Each case releases or
--  replaces an optional value while a reference into it is still in use
--  by an enclosing construct.

with Ada.Text_IO;    use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;

procedure Opt_Corpus2_D45_Interfere is

   type Arr is array (1 .. 4) of Integer;

   type Node is record
      Data  : Arr := (others => 0);
      Name  : String (1 .. 4) := "none";
      Left  : null or Node;
      Right : null or Node;
   end record;
   subtype Tree is null or Node;

   type Holder is record
      Items : Arr := (1, 2, 3, 4);
      Sub   : Tree;
   end record;

   G : Tree;
   H : null or Holder;
   Sink : Integer := 0;

   procedure Reset is
   begin
      G := Node'(Data => (1, 2, 3, 4), Name => "root",
                 Left => Node'(Data => (5, 6, 7, 8), Name => "left", others => <>),
                 Right => null);
      H := Holder'(Items => (1, 2, 3, 4), Sub => G);
   end Reset;

   --  a: callee releases the block of its by-reference actual via a global
   procedure Clear_Left_Then_Use (A : in out Arr) is
   begin
      G.Left := null;
      A (1) := 99;
   end Clear_Left_Then_Use;

   --  b: callee replaces the enclosing optional
   procedure Replace_Root_Then_Use (S : String) is
   begin
      G := Node'(others => <>);
      Sink := Sink + Character'Pos (S (S'First));
   end Replace_Root_Then_Use;

   --  d: function replaces the target's container while the target part is
   --  being assigned
   function Replace_G return Integer is
   begin
      G := null;
      return 7;
   end Replace_G;

   --  e: function with an in out parameter releases the enclosing holder
   function Drop_Holder (A : in out Arr) return Integer is
   begin
      H := null;
      A (2) := 0;
      return A (1);
   end Drop_Holder;

   procedure Try (C : Character) is
   begin
      Reset;
      case C is
         when 'a' => Clear_Left_Then_Use (G.Left.Data);
         when 'b' => Replace_Root_Then_Use (G.Left.Name);
         when 'c' =>
            for E of H.Items loop
               H := null;
               Sink := Sink + E;
            end loop;
         when 'd' => G.Left.Data (1) := Replace_G;
         when 'e' => Sink := Drop_Holder (H.Sub.Data);
         when 'f' =>
            for E of G.Left.Data loop
               G := G.Right;
               E := 0;
            end loop;
         when others => null;
      end case;
      Put_Line (C & ": completed (NOT detected)");
   exception
      when E : Program_Error =>
         Put_Line (C & ": " & Exception_Message (E));
      when E : Constraint_Error =>
         --  d: the right-hand side is evaluated first (allowed order), so
         --  the target name then fails its access check: no interference
         Put_Line (C & ": Constraint_Error " & Exception_Message (E));
   end Try;
begin
   for C in Character range 'a' .. 'f' loop
      Try (C);
   end loop;
   G := null;
   H := null;
end Opt_Corpus2_D45_Interfere;

--  This program interferes on purpose: with the check on, every case
--  raises Program_Error (Constraint_Error for the null access of case
--  d), which is the expected output of the check-on cases. With -gnatp
--  the interference is erroneous (the review run printed "NOT detected"
--  and then died with Storage_Error): the -gnatp variants are only
--  compiled, never run (and never run under valgrind).

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: a: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: b: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: c: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: d: Constraint_Error opt_corpus2_d45_interfere.adb:84 access check failed
--  OUTPUT: e: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: f: System.Optional_Pins.Raise_In_Use: optional object is in use

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: a: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: b: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: c: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: d: Constraint_Error opt_corpus2_d45_interfere.adb:84 access check failed
--  OUTPUT: e: System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: f: System.Optional_Pins.Raise_In_Use: optional object is in use

--  TEST: compile -gnatX0 -gnatp

--  TEST: compile -gnatX0 -gnatp -O2
