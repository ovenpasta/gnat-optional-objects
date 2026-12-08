--  Command: gcc -c -gnatX0 -gnatp crash_elsif_declare_expr_optional_gnatp.adb
--  Actual:  GNAT BUG DETECTED ... Storage_Error stack overflow or erroneous
--           memory access, Error detected at line 32 (the "if" of the elsif)
--  Expected: compiles (it does without -gnatp, and with -gnatp when the
--           declare expression is replaced by Sz (G.Right))
--  Fuzz seed 7210424 (compiler_crash_p0).  Stock GNAT 16.1 bug
--  stock_elsif_declare_expr: a declare expression whose constant needs
--  finalization (here the optional wrapper of Tree) in an elsif condition of
--  an if statement nested in ones whose conditions have actions; the crash
--  stack (Sinfo.Nodes.Sloc <- Debug_A_Entry <- Sem.Analyze <-
--  Analyze_And_Resolve <- Analyze_If_Statement.Analyze_Cond_Then) is the
--  one of the pristine controls crash_elsif_declare_expr_pristine_also.adb
--  and stock_elsif_declare_expr_nested_pristine_also.adb (controlled
--  constant, no optional object).  The classifier missed the seed only
--  because the "--R" lines left at column 0 by the reject loop (line 34)
--  stopped its forward scan from the "if" to the elsif (run.py is_comment).
procedure Crash_Elsif_Declare_Expr_Optional_Gnatp is
   type Leaf is record
      K : Integer := 0;
   end record;
   type Node is record
      L : null or Leaf;
      Right : null or Node;
   end record;
   subtype Tree is null or Node;
   G : null or Node;
   LT : Tree;
   function Sz (T : Tree) return Natural is (if T = null then 0 else 1);
begin
   if LT /= null and then LT.L = null then
      if G /= null and then G.L /= null then
         if not ((G.L /= null) or else (8 <= G.L.K)) then
            null;
--R         Removed (G);
         elsif (declare C : constant Tree := G.Right; begin Sz (C)) in 1 .. 5 then
            null;
         end if;
      end if;
   end if;
end Crash_Elsif_Declare_Expr_Optional_Gnatp;
