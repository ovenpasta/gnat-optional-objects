--  Abort deferral (review6/rt/atc_adjust.adb, item 8): an assignment to an
--  optional object is abort-deferred (RM 9.8(11)) as an assignment of a
--  controlled type is: the deep copy of the source, with the user-defined
--  Adjust of its controlled parts, is not interrupted by the abort of an
--  asynchronous select (the abort used to be delivered inside the user
--  Adjust, and the partial copy leaked).

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Abort_Adj_P; use Opt_Abort_Adj_P;
procedure Opt_Abort_Adjust is
   PX, PY : Node;
   N      : constant := 50;
   Hits   : array (1 .. 2) of Natural := (0, 0);
begin
   Src := Leaf'(V => <>, L => Leaf'(V => <>, L => null));
   OX := Node'(P => <>, S => <>);
   for Kind in 1 .. 2 loop
      for I in 1 .. N loop
         In_Adjust := False;
         select
            delay 0.0001;
         then abort
            for J in 1 .. 2_000 loop
               if Kind = 1 then
                  PY := PX;
               else
                  OY := OX;
               end if;
            end loop;
         end select;
         if In_Adjust then
            Hits (Kind) := Hits (Kind) + 1;
         end if;
      end loop;
   end loop;
   Put_Line ("plain controlled assignment: aborts delivered inside Adjust"
             & Hits (1)'Image);
   Put_Line ("optional assignment: aborts delivered inside Adjust"
             & Hits (2)'Image);
   OX := null; OY := null; Src := null; Scratch := null;
end Opt_Abort_Adjust;

--  TEST: run -gnatX0
--  WITH: support/opt_abort_adj_p.ads support/opt_abort_adj_p.adb
--  VALGRIND-TASKING
--  OUTPUT: plain controlled assignment: aborts delivered inside Adjust 0
--  OUTPUT: optional assignment: aborts delivered inside Adjust 0

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_abort_adj_p.ads support/opt_abort_adj_p.adb
--  VALGRIND-TASKING
--  OUTPUT: plain controlled assignment: aborts delivered inside Adjust 0
--  OUTPUT: optional assignment: aborts delivered inside Adjust 0
