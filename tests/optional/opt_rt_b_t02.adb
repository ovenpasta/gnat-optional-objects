--  Run time of the interference check, ported from tools/review8/b/t02.adb
--  (review 8 run-time stress programs).

--  Release from the Finalize of a controlled object local to a task body,
--  at task termination, while another task (H) holds a pin on the block
--  (H is blocked on an entry inside the call holding the pin).
--  (a) explicit release (X := null) in Finalize: Program_Error inside
--      Finalize (caught there), X still set, block intact.
--  (b) implicit release (assignment of the enclosing record E, whose
--      finalization of the old component detaches the block): Program_Error
--      in Finalize (caught there), E.O null, block stays valid for H, and
--      is finalized and freed once, by H, at its last unpin.
--  Expected (deterministic):
--    a: PE in Finalize, H reads 1, X set
--    b: PE in Finalize, H reads 1, E.O null, Rec finalized 1
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Opt_Rt_B_T02 is
   Finalized : Natural := 0;
   pragma Atomic (Finalized);
   type Ctl is new Ada.Finalization.Controlled with null record;
   overriding procedure Finalize (C : in out Ctl);
   overriding procedure Finalize (C : in out Ctl) is
   begin
      Finalized := Finalized + 1;
   end Finalize;

   type Arr is array (1 .. 64) of Integer;
   type Rec is record
      A : Arr := (others => 1);
      C : Ctl;
   end record;
   X : null or Rec;
   type Base is tagged record
      I : Integer := 0;
   end record;
   type Ext is new Base with record
      O : null or Rec;
   end record;
   E : Ext;

   Msg : String (1 .. 30) := (others => ' ');
   Mode : Character := 'a';
   pragma Atomic (Mode);

   type Releaser is new Ada.Finalization.Limited_Controlled with null record;
   overriding procedure Finalize (R : in out Releaser);
   overriding procedure Finalize (R : in out Releaser) is
   begin
      if Mode = 'a' then
         X := null;
      else
         E := (I => 2, O => null);
      end if;
      Msg (1 .. 9) := "released ";
   exception
      when Program_Error => Msg (1 .. 15) := "PE in Finalize ";
   end Finalize;

   protected Gate is
      procedure Pinned;
      entry Wait_Pinned;
      procedure Open;
      entry Wait;
   private
      P, O : Boolean := False;
   end Gate;
   protected body Gate is
      procedure Pinned is begin P := True; end Pinned;
      entry Wait_Pinned when P is begin P := False; end Wait_Pinned;
      procedure Open is begin O := True; end Open;
      entry Wait when O is begin O := False; end Wait;
   end Gate;

   Got : Integer := 0;
   pragma Atomic (Got);

   procedure Use_A (A : in out Arr) is
   begin
      Gate.Pinned;
      Gate.Wait;
      A (2) := 7;
      Got := A (64);
   end Use_A;

   task type Holder (M : Character);
   task body Holder is
   begin
      if M = 'a' then
         Use_A (X.A);
      else
         Use_A (E.O.A);
      end if;
   end Holder;

   task type Killer;
   task body Killer is
      R : Releaser;   --  finalized when the task terminates
   begin
      Gate.Wait_Pinned;
   end Killer;

begin
   X := (others => <>);
   Mode := 'a';
   declare
      H : Holder ('a');
   begin
      declare
         K : Killer;
      begin
         null;
      end;  --  K terminated (its Finalize ran)
      Gate.Open;
   end;
   Put_Line ("a: " & Msg (1 .. 15) & ", H reads" & Got'Image
             & ", X " & (if X = null then "null" else "set"));
   X := null;

   Msg := (others => ' ');
   E.O := Rec'(others => <>);
   Finalized := 0;
   Mode := 'b';
   declare
      H : Holder ('b');
   begin
      declare
         K : Killer;
      begin
         null;
      end;
      Put_Line ("b: before open: finalized" & Finalized'Image);
      Gate.Open;
   end;
   Put_Line ("b: " & Msg (1 .. 15) & ", H reads" & Got'Image
             & ", E.O " & (if E.O = null then "null" else "set")
             & ", Rec finalized" & Finalized'Image);
end Opt_Rt_B_T02;

--  TEST: run -gnatX0
--  SKIP-WITH: -gnatp the program waits for the Program_Error of the interference check, which -gnatp suppresses
--  VALGRIND-TASKING
--  OUTPUT: a: PE in Finalize , H reads 1, X set
--  OUTPUT: b: before open: finalized 0
--  OUTPUT: b: PE in Finalize , H reads 1, E.O null, Rec finalized 1
