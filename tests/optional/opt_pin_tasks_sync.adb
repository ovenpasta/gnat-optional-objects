--  Interference check (pins) across tasks, review6/s/b01.adb: a task holds a
--  reference into the value of an optional object (a by-reference actual,
--  pinned) while another task, properly synchronised with it, releases the
--  object. The pins of every task are seen by every task (shared pin table
--  of programs with tasking): the release raises Program_Error in the task
--  that attempts it, before anything is changed, and the exception is then
--  propagated as Ada defines:
--    V1  accept body releases the caller's object: Program_Error in the
--        acceptor (accept statement) and in the caller (entry call);
--    V2  protected entry body executed by another task (proxy model, the
--        barrier is opened by Opener): Program_Error in the caller only;
--    V3  the caller holds a by-reference actual while an entry call makes
--        another task release the object in an accept body: Program_Error
--        in that task and in the caller;
--    V4  a task created during the call releases the object and is
--        awaited: Program_Error in that task only, the call completes;
--    V5  hand-off with Ada.Synchronous_Task_Control: Program_Error in the
--        releasing task only, the call completes;
--    V6  requeue: the entry call is requeued to an entry whose accept body
--        releases the object: Program_Error in the acceptor and in the
--        caller.
--  The outcomes are recorded by each task and printed by the main task
--  after the tasks of the variant have terminated (deterministic output).

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Synchronous_Task_Control; use Ada.Synchronous_Task_Control;
procedure Opt_Pin_Tasks_Sync is
   type Arr is array (1 .. 64) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   X : null or Rec;

   procedure Kill_And_Reuse is
   begin
      X := null;
      declare
         Junk : null or Rec := (A => (others => 99));
      begin
         null;
      end;
   end Kill_And_Reuse;

   type Outcome is (None, Done, PE);
   Caller, Other : Outcome := None;
   pragma Volatile (Caller);
   pragma Volatile (Other);

   procedure Report (V : String) is
   begin
      Put_Line (V & ": caller " & Caller'Image & ", other task " & Other'Image
                & ", X" & (if X = null then " null" else ".A (1) =" & X.A (1)'Image));
      X := (A => (others => 1));
      Caller := None;
      Other := None;
   end Report;

   procedure V1 is
      task T1 is
         entry E (A : in out Arr);
      end T1;
      task body T1 is
      begin
         accept E (A : in out Arr) do
            Kill_And_Reuse;
            A (1) := 5;
         end E;
         Other := Done;
      exception
         when Program_Error => Other := PE;
      end T1;
   begin
      T1.E (X.A);
      Caller := Done;
   exception
      when Program_Error => Caller := PE;
   end V1;

   protected PO is
      entry E (A : in out Arr);
      procedure Open;
      function Waiting return Natural;
   private
      Opened : Boolean := False;
   end PO;
   protected body PO is
      entry E (A : in out Arr) when Opened is
      begin
         Opened := False;
         Kill_And_Reuse;
         A (1) := 6;
      end E;
      procedure Open is
      begin
         Opened := True;
      end Open;
      function Waiting return Natural is (E'Count);
   end PO;

   procedure V2 is
      task Opener is
         entry Go;
      end Opener;
      task body Opener is
      begin
         accept Go;
         while PO.Waiting = 0 loop
            delay 0.01;
         end loop;
         PO.Open;   --  the entry body is executed by Opener
         Other := Done;
      exception
         when Program_Error => Other := PE;
      end Opener;
   begin
      Opener.Go;
      PO.E (X.A);
      Caller := Done;
   exception
      when Program_Error => Caller := PE;
   end V2;

   procedure V3 is
      task T3 is
         entry Release;
      end T3;
      task body T3 is
      begin
         accept Release do
            Kill_And_Reuse;
         end Release;
         Other := Done;
      exception
         when Program_Error => Other := PE;
      end T3;
      procedure P3 (A : in out Arr) is
      begin
         T3.Release;
         A (2) := 7;
      end P3;
   begin
      P3 (X.A);
      Caller := Done;
   exception
      when Program_Error => Caller := PE;
   end V3;

   procedure V4 is
      procedure P4 (A : in out Arr) is
      begin
         declare
            task K;
            task body K is
            begin
               Kill_And_Reuse;
               Other := Done;
            exception
               when Program_Error => Other := PE;
            end K;
         begin
            null;
         end;   --  awaits K
         A (2) := 8;
      end P4;
   begin
      P4 (X.A);
      Caller := Done;
   exception
      when Program_Error => Caller := PE;
   end V4;

   procedure V5 is
      SO : Suspension_Object;
      task T5 is
         entry Go;
      end T5;
      task body T5 is
      begin
         accept Go;
         begin
            Kill_And_Reuse;
            Other := Done;
         exception
            when Program_Error => Other := PE;
         end;
         Set_True (SO);
      end T5;
      procedure P5 (A : in out Arr) is
      begin
         T5.Go;
         Suspend_Until_True (SO);
         A (2) := 9;
      end P5;
   begin
      P5 (X.A);
      Caller := Done;
   exception
      when Program_Error => Caller := PE;
   end V5;

   procedure V6 is
      task T6 is
         entry E1 (A : in out Arr);
         entry E2 (A : in out Arr);
      end T6;
      task body T6 is
      begin
         accept E1 (A : in out Arr) do
            requeue E2;
         end E1;
         accept E2 (A : in out Arr) do
            Kill_And_Reuse;
            A (1) := 10;
         end E2;
         Other := Done;
      exception
         when Program_Error => Other := PE;
      end T6;
   begin
      T6.E1 (X.A);
      Caller := Done;
   exception
      when Program_Error => Caller := PE;
   end V6;

begin
   X := (A => (others => 1));
   V1; Report ("V1");
   V2; Report ("V2");
   V3; Report ("V3");
   V4; Report ("V4");
   V5; Report ("V5");
   V6; Report ("V6");
   X := null;
end Opt_Pin_Tasks_Sync;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: V1: caller PE, other task PE, X.A (1) = 1
--  OUTPUT: V2: caller PE, other task DONE, X.A (1) = 1
--  OUTPUT: V3: caller PE, other task PE, X.A (1) = 1
--  OUTPUT: V4: caller DONE, other task PE, X.A (1) = 1
--  OUTPUT: V5: caller DONE, other task PE, X.A (1) = 1
--  OUTPUT: V6: caller PE, other task PE, X.A (1) = 1

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: V1: caller PE, other task PE, X.A (1) = 1
--  OUTPUT: V2: caller PE, other task DONE, X.A (1) = 1
--  OUTPUT: V3: caller PE, other task PE, X.A (1) = 1
--  OUTPUT: V4: caller DONE, other task PE, X.A (1) = 1
--  OUTPUT: V5: caller DONE, other task PE, X.A (1) = 1
--  OUTPUT: V6: caller PE, other task PE, X.A (1) = 1
