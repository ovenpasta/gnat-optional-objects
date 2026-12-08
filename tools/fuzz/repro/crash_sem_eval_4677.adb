--  Fuzzer finding (seed 6 of the first sweep, reduced by hand).
--  Compiler crash with the interference check on; compiles with -gnatp.
--
--  Command:  gcc -c -gnatX0 crash_sem_eval_4677.adb
--  Actual:   +===GNAT BUG DETECTED===+
--            | 16.1.0 (x86_64-pc-linux-gnu) Program_Error sem_eval.adb:4677 explicit raise|
--            | Error detected at crash_sem_eval_4677.adb:26:13 |
--  Expected: compiles (it does with -gnatp, or without the enclosing
--            "if True then", or with "null;" instead of "return;", or with
--            the inner condition not parenthesized as "(A and then B) and then C").
--  Not in the known-not-done list.

procedure Crash_Sem_Eval_4677 is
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
   P;
end Crash_Sem_Eval_4677;
