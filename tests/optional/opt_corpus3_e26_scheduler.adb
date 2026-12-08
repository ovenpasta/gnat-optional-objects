--  Review 8 corpus program (tools/review8/c/src/e26_scheduler.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Job scheduler over a dependency DAG. Jobs live in an array of optional
--  job records (slots can be empty); dependencies are index links held in
--  an optional list inside each job; each job may carry an optional
--  resource requirement and an optional result record once run. Kahn's
--  topological sort, critical-path lengths, cycle detection, removal of a
--  job (with its incoming links), slot reuse, and list-scheduling onto two
--  machines.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E26_Scheduler is

   Max_Jobs : constant := 12;
   subtype Job_Id is Positive range 1 .. Max_Jobs;

   type Dep is record
      On   : Job_Id;
      Next : null or Dep;
   end record;
   subtype Deps is null or Dep;

   type Resource is record
      Machine : Character;   --  'A', 'B' or '*'
   end record;

   type Result is record
      Start, Finish : Natural;
      Machine       : Character;
   end record;

   type Job is record
      Name     : String (1 .. 4);
      Duration : Positive;
      Needs    : Deps;
      Res      : null or Resource;
      Done     : null or Result;
   end record;

   type Job_Table is array (Job_Id) of null or Job;

   Jobs : Job_Table;

   procedure Add_Job (Id : Job_Id; Name : String; Dur : Positive;
                      Machine : Character := ' ')
   is
   begin
      Jobs (Id) := Job'(Name => Name, Duration => Dur, Needs => null,
                        Res => (if Machine = ' ' then null
                                else Resource'(Machine => Machine)),
                        Done => null);
   end Add_Job;

   procedure Add_Dep (Id, On : Job_Id) is
   begin
      Jobs (Id).Needs := Dep'(On => On, Next => Jobs (Id).Needs);
   end Add_Dep;

   procedure Remove_Links (L : in out Deps; To : Job_Id) is
   begin
      if L = null then
         return;
      elsif L.On = To then
         L := L.Next;
         Remove_Links (L, To);
      else
         Remove_Links (L.Next, To);
      end if;
   end Remove_Links;

   procedure Remove_Job (Id : Job_Id) is
   begin
      Jobs (Id) := null;
      for J of Jobs loop
         if J /= null then
            Remove_Links (J.Needs, Id);
         end if;
      end loop;
   end Remove_Job;

   function Dep_Count (L : Deps) return Natural is
     (if L = null then 0 else 1 + Dep_Count (L.Next));

   type Id_Array is array (Positive range <>) of Job_Id;
   type Nat_Array is array (Job_Id) of Natural;

   procedure Topo (Order : out Id_Array; Count : out Natural;
                   Cyclic : out Boolean)
   is
      In_Deg : Nat_Array := (others => 0);
      Ready  : Id_Array (1 .. Max_Jobs);
      N_Rdy  : Natural := 0;
      Live   : Natural := 0;
      Cur    : Deps;
   begin
      Count := 0;
      for I in Job_Id loop
         if Jobs (I) /= null then
            Live := Live + 1;
            In_Deg (I) := Dep_Count (Jobs (I).Needs);
            if In_Deg (I) = 0 then
               N_Rdy := N_Rdy + 1;
               Ready (N_Rdy) := I;
            end if;
         end if;
      end loop;
      while N_Rdy > 0 loop
         --  take the smallest ready id for determinism
         declare
            Best : Positive := 1;
            Id   : Job_Id;
         begin
            for K in 2 .. N_Rdy loop
               if Ready (K) < Ready (Best) then
                  Best := K;
               end if;
            end loop;
            Id := Ready (Best);
            Ready (Best) := Ready (N_Rdy);
            N_Rdy := N_Rdy - 1;
            Count := Count + 1;
            Order (Count) := Id;
            for J in Job_Id loop
               if Jobs (J) /= null then
                  Cur := Jobs (J).Needs;
                  while Cur /= null loop
                     if Cur.On = Id then
                        In_Deg (J) := In_Deg (J) - 1;
                        if In_Deg (J) = 0 then
                           N_Rdy := N_Rdy + 1;
                           Ready (N_Rdy) := J;
                        end if;
                     end if;
                     Cur := Cur.Next;
                  end loop;
               end if;
            end loop;
         end;
      end loop;
      Cyclic := Count < Live;
   end Topo;

   function Critical (Id : Job_Id) return Natural is
      Best : Natural := 0;
      Cur  : Deps := Jobs (Id).Needs;
   begin
      while Cur /= null loop
         Best := Natural'Max (Best, Critical (Cur.On));
         Cur := Cur.Next;
      end loop;
      return Best + Jobs (Id).Duration;
   end Critical;

   procedure Schedule is
      Order    : Id_Array (1 .. Max_Jobs);
      N        : Natural;
      Cyc      : Boolean;
      Free_At  : array (Character range 'A' .. 'B') of Natural := (0, 0);
   begin
      Topo (Order, N, Cyc);
      if Cyc then
         Put_Line ("cycle detected: only" & N'Image & " jobs schedulable");
      end if;
      for K in 1 .. N loop
         declare
            Id    : constant Job_Id := Order (K);
            Ready : Natural := 0;
            Cur   : Deps := Jobs (Id).Needs;
            M     : Character;
         begin
            while Cur /= null loop
               Ready := Natural'Max (Ready, Jobs (Cur.On).Done.Finish);
               Cur := Cur.Next;
            end loop;
            if Jobs (Id).Res /= null and then Jobs (Id).Res.Machine /= '*'
            then
               M := Jobs (Id).Res.Machine;
            else
               M := (if Free_At ('A') <= Free_At ('B') then 'A' else 'B');
            end if;
            declare
               S : constant Natural := Natural'Max (Ready, Free_At (M));
            begin
               Jobs (Id).Done := Result'(Start => S,
                                         Finish => S + Jobs (Id).Duration,
                                         Machine => M);
               Free_At (M) := S + Jobs (Id).Duration;
            end;
         end;
      end loop;
   end Schedule;

   procedure Report (Title : String) is
      Span : Natural := 0;
   begin
      Put_Line (Title & ":");
      for I in Job_Id loop
         if Jobs (I) /= null then
            Put ("  " & I'Image & " " & Jobs (I).Name & " dur" &
                 Jobs (I).Duration'Image & " deps" &
                 Dep_Count (Jobs (I).Needs)'Image);
            if Jobs (I).Done /= null then
               Put (" @" & Jobs (I).Done.Start'Image & ".." &
                    Jobs (I).Done.Finish'Image & " on " &
                    Jobs (I).Done.Machine);
               Span := Natural'Max (Span, Jobs (I).Done.Finish);
            else
               Put (" not run");
            end if;
            Put_Line (" crit" & Critical (I)'Image);
         end if;
      end loop;
      Put_Line ("  makespan" & Span'Image);
   end Report;

   procedure Reset is
   begin
      for J of Jobs loop
         if J /= null then
            J.Done := null;
         end if;
      end loop;
   end Reset;

begin
   Add_Job (1, "spec", 2);
   Add_Job (2, "dsgn", 3);
   Add_Job (3, "code", 5, 'A');
   Add_Job (4, "test", 4);
   Add_Job (5, "docs", 2, 'B');
   Add_Job (6, "pack", 1);
   Add_Job (7, "ship", 1, '*');
   Add_Dep (2, 1);
   Add_Dep (3, 2);
   Add_Dep (4, 3);
   Add_Dep (5, 2);
   Add_Dep (6, 4);
   Add_Dep (6, 5);
   Add_Dep (7, 6);
   Schedule;
   Report ("plan 1");

   --  remove docs, add a review job that reuses its slot
   Reset;
   Remove_Job (5);
   Add_Job (5, "revw", 3);
   Add_Dep (5, 3);
   Add_Dep (6, 5);
   Schedule;
   Report ("plan 2");

   --  introduce a cycle (spec depends on ship), then remove it again
   Reset;
   Add_Dep (1, 7);
   declare
      Order : Id_Array (1 .. Max_Jobs);
      N     : Natural;
      Cyc   : Boolean;
   begin
      Topo (Order, N, Cyc);
      Put_Line ("cyclic: " & Cyc'Image & " sorted" & N'Image);
   end;
   Remove_Links (Jobs (1).Needs, 7);
   Add_Job (9, "xtra", 2);
   Add_Dep (9, 1);
   Add_Dep (7, 9);
   Schedule;
   Report ("plan 3");
end Opt_Corpus3_E26_Scheduler;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: plan 1:
--  OUTPUT:    1 spec dur 2 deps 0 @ 0.. 2 on A crit 2
--  OUTPUT:    2 dsgn dur 3 deps 1 @ 2.. 5 on B crit 5
--  OUTPUT:    3 code dur 5 deps 1 @ 5.. 10 on A crit 10
--  OUTPUT:    4 test dur 4 deps 1 @ 10.. 14 on B crit 14
--  OUTPUT:    5 docs dur 2 deps 1 @ 14.. 16 on B crit 7
--  OUTPUT:    6 pack dur 1 deps 2 @ 16.. 17 on A crit 15
--  OUTPUT:    7 ship dur 1 deps 1 @ 17.. 18 on B crit 16
--  OUTPUT:   makespan 18
--  OUTPUT: plan 2:
--  OUTPUT:    1 spec dur 2 deps 0 @ 0.. 2 on A crit 2
--  OUTPUT:    2 dsgn dur 3 deps 1 @ 2.. 5 on B crit 5
--  OUTPUT:    3 code dur 5 deps 1 @ 5.. 10 on A crit 10
--  OUTPUT:    4 test dur 4 deps 1 @ 10.. 14 on B crit 14
--  OUTPUT:    5 revw dur 3 deps 1 @ 10.. 13 on A crit 13
--  OUTPUT:    6 pack dur 1 deps 2 @ 14.. 15 on A crit 15
--  OUTPUT:    7 ship dur 1 deps 1 @ 15.. 16 on B crit 16
--  OUTPUT:   makespan 16
--  OUTPUT: cyclic: TRUE sorted 0
--  OUTPUT: plan 3:
--  OUTPUT:    1 spec dur 2 deps 0 @ 0.. 2 on A crit 2
--  OUTPUT:    2 dsgn dur 3 deps 1 @ 2.. 5 on B crit 5
--  OUTPUT:    3 code dur 5 deps 1 @ 5.. 10 on A crit 10
--  OUTPUT:    4 test dur 4 deps 1 @ 10.. 14 on B crit 14
--  OUTPUT:    5 revw dur 3 deps 1 @ 10.. 13 on A crit 13
--  OUTPUT:    6 pack dur 1 deps 2 @ 14.. 15 on A crit 15
--  OUTPUT:    7 ship dur 1 deps 2 @ 16.. 17 on A crit 16
--  OUTPUT:    9 xtra dur 2 deps 1 @ 14.. 16 on B crit 4
--  OUTPUT:   makespan 17

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: plan 1:
--  OUTPUT:    1 spec dur 2 deps 0 @ 0.. 2 on A crit 2
--  OUTPUT:    2 dsgn dur 3 deps 1 @ 2.. 5 on B crit 5
--  OUTPUT:    3 code dur 5 deps 1 @ 5.. 10 on A crit 10
--  OUTPUT:    4 test dur 4 deps 1 @ 10.. 14 on B crit 14
--  OUTPUT:    5 docs dur 2 deps 1 @ 14.. 16 on B crit 7
--  OUTPUT:    6 pack dur 1 deps 2 @ 16.. 17 on A crit 15
--  OUTPUT:    7 ship dur 1 deps 1 @ 17.. 18 on B crit 16
--  OUTPUT:   makespan 18
--  OUTPUT: plan 2:
--  OUTPUT:    1 spec dur 2 deps 0 @ 0.. 2 on A crit 2
--  OUTPUT:    2 dsgn dur 3 deps 1 @ 2.. 5 on B crit 5
--  OUTPUT:    3 code dur 5 deps 1 @ 5.. 10 on A crit 10
--  OUTPUT:    4 test dur 4 deps 1 @ 10.. 14 on B crit 14
--  OUTPUT:    5 revw dur 3 deps 1 @ 10.. 13 on A crit 13
--  OUTPUT:    6 pack dur 1 deps 2 @ 14.. 15 on A crit 15
--  OUTPUT:    7 ship dur 1 deps 1 @ 15.. 16 on B crit 16
--  OUTPUT:   makespan 16
--  OUTPUT: cyclic: TRUE sorted 0
--  OUTPUT: plan 3:
--  OUTPUT:    1 spec dur 2 deps 0 @ 0.. 2 on A crit 2
--  OUTPUT:    2 dsgn dur 3 deps 1 @ 2.. 5 on B crit 5
--  OUTPUT:    3 code dur 5 deps 1 @ 5.. 10 on A crit 10
--  OUTPUT:    4 test dur 4 deps 1 @ 10.. 14 on B crit 14
--  OUTPUT:    5 revw dur 3 deps 1 @ 10.. 13 on A crit 13
--  OUTPUT:    6 pack dur 1 deps 2 @ 14.. 15 on A crit 15
--  OUTPUT:    7 ship dur 1 deps 2 @ 16.. 17 on A crit 16
--  OUTPUT:    9 xtra dur 2 deps 1 @ 14.. 16 on B crit 4
--  OUTPUT:   makespan 17
