--  Run time of the interference check, ported from tools/review8/b/t07.adb
--  (review 8 run-time stress programs).

pragma Locking_Policy (Ceiling_Locking);
--  Ceiling locking: pins taken inside protected procedures/functions of
--  objects with high ceilings, by tasks of high priority (and inside an
--  entry body run by a proxy task), plus an interfering release inside a
--  protected procedure. Expected (deterministic):
--    sum ok 4 x 500, PE 500, final release ok
with Ada.Text_IO; use Ada.Text_IO;
with System;
procedure Opt_Rt_B_T07 is
   type Node is record
      Data        : Integer := 0;
      Left, Right : null or Node;
   end record;
   procedure Insert (T : in out null or Node; V : Integer) is
   begin
      if T = null then
         T := Node'(Data => V, Left => null, Right => null);
      elsif V < T.Data then Insert (T.Left, V);
      else Insert (T.Right, V);
      end if;
   end Insert;
   function Sum (T : null or Node) return Integer is
     (if T = null then 0 else T.Data + Sum (T.Left) + Sum (T.Right));

   Shared : null or Node;
   procedure Clobber (T : in out Node) is
   begin
      Shared := null;  --  Program_Error (T is in the block)
      T.Data := -1;
   end Clobber;

   protected PO is
      pragma Priority (System.Priority'Last);
      function Total return Integer;
      procedure Interfere (PE : in out Natural);
      entry Wait_Total (S : out Integer);
      procedure Open;
   private
      Opened : Boolean := False;
   end PO;
   protected body PO is
      function Total return Integer is (Sum (Shared));
      procedure Interfere (PE : in out Natural) is
      begin
         Clobber (Shared);
      exception
         when Program_Error => PE := PE + 1;
      end Interfere;
      entry Wait_Total (S : out Integer) when Opened is
      begin
         S := Sum (Shared);
         Opened := False;
      end Wait_Total;
      procedure Open is begin Opened := True; end Open;
   end PO;

   Expected : Integer;
   Ok : array (1 .. 4) of Natural := (others => 0);
   pragma Volatile_Components (Ok);
   task type Worker (Id : Positive) is
      pragma Priority (System.Priority'Last);
   end Worker;
   task body Worker is
      S : Integer;
   begin
      for I in 1 .. 500 loop
         if Id = 4 then
            select
               PO.Wait_Total (S);
            or
               delay 0.0;
               PO.Open;
               PO.Wait_Total (S);
            end select;
         else
            S := PO.Total;
         end if;
         if S = Expected then Ok (Id) := Ok (Id) + 1; end if;
      end loop;
   end Worker;
   PEs : Natural := 0;
begin
   for V in 1 .. 100 loop Insert (Shared, (V * 37) mod 101); end loop;
   Expected := Sum (Shared);
   declare
      W1 : Worker (1); W2 : Worker (2); W3 : Worker (3); W4 : Worker (4);
   begin
      for I in 1 .. 500 loop PO.Interfere (PEs); end loop;
   end;
   Put_Line ("sum " & (if Ok = (500, 500, 500, 500) then "ok 4 x 500" else "WRONG")
             & ", PE" & PEs'Image & ", final release "
             & (if Shared /= null then "ok" else "WRONG"));
   Shared := null;
end Opt_Rt_B_T07;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: sum ok 4 x 500, PE 500, final release ok
