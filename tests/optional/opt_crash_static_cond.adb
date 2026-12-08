--  Review 8 item 4: a condition that becomes static after the region of
--  the interference check was established for it (the dereference is in
--  an operand folded away) used to crash Sem_Ch5.Check_Unreachable_Code
--  (Program_Error at sem_eval.adb:4677) after the condition had been
--  replaced by a variable (review8/fuzz/repro/crash_sem_eval_4677.adb).

procedure Opt_Crash_Static_Cond is
   type Leaf is record
      K : Integer := 0;
   end record;
   type Node is record
      L    : null or Leaf;
      Left : null or Node;
   end record;
   GN : Node;
   procedure P is
   begin
      if True then
         if (GN.Left.L = null and then False) and then True then
            return;
         end if;
      end if;
   end P;
begin
   GN.Left := Node'(L => Leaf'(K => 1), Left => null);
   P;
end Opt_Crash_Static_Cond;

--  TEST: run -gnatX0

--  TEST: run -gnatX0 -gnatp
