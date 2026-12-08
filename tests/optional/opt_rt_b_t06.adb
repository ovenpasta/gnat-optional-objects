--  Run time of the interference check, ported from tools/review8/b/t06.adb
--  (review 8 run-time stress programs).

--  Task churn: 3000 short tasks (at most ~8 alive at a time) each pin
--  their own optional (recursive tree walks, > 64 nested pins for some)
--  and put/get records with optional components through a protected
--  queue (the records are moved through the queue: Put copies into the
--  queue, Get copies out, the queue slot is released). Exercises table
--  claim / give-back / reuse.
--  Expected (deterministic):
--    churn: tasks 3000 sum ok, PE 0
--    queue empty, pins in use 0
with Ada.Text_IO; use Ada.Text_IO;
with System.Optional_Pins;
procedure Opt_Rt_B_T06 is
   type Node is record
      Data        : Integer := 0;
      Left, Right : null or Node;
   end record;

   procedure Insert (T : in out null or Node; V : Integer) is
   begin
      if T = null then
         T := Node'(Data => V, Left => null, Right => null);
      elsif V < T.Data then
         Insert (T.Left, V);
      else
         Insert (T.Right, V);
      end if;
   end Insert;

   function Sum (T : null or Node) return Integer is
     (if T = null then 0 else T.Data + Sum (T.Left) + Sum (T.Right));

   type Item is record
      Key : Integer := 0;
      Tree : null or Node;
   end record;
   type Items is array (1 .. 64) of Item;

   protected Queue is
      procedure Put (I : Item);
      entry Get (I : out Item);
      function Length return Natural;
   private
      Q : Items;
      N : Natural := 0;
   end Queue;
   protected body Queue is
      procedure Put (I : Item) is
      begin
         N := N + 1;
         Q (N) := I;
      end Put;
      entry Get (I : out Item) when N > 0 is
      begin
         I := Q (N);
         Q (N) := (Key => 0, Tree => null);
         N := N - 1;
      end Get;
      function Length return Natural is (N);
   end Queue;

   protected Stats is
      procedure Add (S : Integer; Bad : Boolean);
      entry Slot;
      procedure Done;
      function Total return Integer;
      function Errors return Natural;
   private
      T : Integer := 0;
      E : Natural := 0;
      Alive : Natural := 0;
   end Stats;
   protected body Stats is
      procedure Add (S : Integer; Bad : Boolean) is
      begin
         T := T + S;
         if Bad then E := E + 1; end if;
      end Add;
      entry Slot when Alive < 8 is begin Alive := Alive + 1; end Slot;
      procedure Done is begin Alive := Alive - 1; end Done;
      function Total return Integer is (T);
      function Errors return Natural is (E);
   end Stats;

   task type Short (Id : Positive);
   task body Short is
      Own : null or Node;
      It  : Item;
      Depth : constant Positive := (if Id mod 10 = 0 then 80 else 5);
      S : Integer := 0;
   begin
      for K in 1 .. Depth loop
         Insert (Own, K);       --  degenerate for Depth 80: > 64 pins
      end loop;
      S := Sum (Own);
      It := (Key => Id, Tree => Own);
      Queue.Put (It);
      Queue.Get (It);
      S := S + Sum (It.Tree) - Sum (Own);
      Own := null;
      It := (Key => 0, Tree => null);
      Stats.Add (S, False);
      Stats.Done;
   exception
      when Program_Error =>
         Stats.Add (0, True);
         Stats.Done;
   end Short;

   type Short_Access is access Short;
   P : Short_Access;
   N : constant := 3000;
   Expected : Integer := 0;
begin
   for Id in 1 .. N loop
      Expected := Expected + (if Id mod 10 = 0 then 80 * 81 / 2 else 15);
      Stats.Slot;
      P := new Short (Id);
   end loop;
   while Stats.Errors + 0 = 0 and then Stats.Total /= Expected loop
      delay 0.001;
   end loop;
   delay 0.05;
   Put_Line ("churn: tasks" & N'Image & " sum "
             & (if Stats.Total = Expected then "ok" else "WRONG" & Stats.Total'Image)
             & ", PE" & Stats.Errors'Image);
   Put_Line ((if Queue.Length = 0 then "queue empty" else "queue NOT empty")
             & ", pins in use" & System.Optional_Pins.Pins_In_Use'Image);
end Opt_Rt_B_T06;

--  TEST: run -gnatX0
--  OUTPUT: churn: tasks 3000 sum ok, PE 0
--  OUTPUT: queue empty, pins in use 0
