--  Fuzzer finding (seed 1041, reduced with reduce.py then by hand).
--  Compiler crash: a declare expression with a constant of an optional type
--  in an elsif condition. Also with -gnatp.
--  PRE-EXISTING upstream bug: stock GNAT 16.1 crashes the same way with a
--  controlled constant: crash_elsif_declare_expr_pristine_also.adb
--  (gcc -Bgcc/pristine/ -c -gnat2022 ...).
--
--  Command:  gcc -c -gnatX0 crash_elsif_declare_expr_stack_overflow.adb
--  Actual:   GNAT BUG DETECTED ... Storage_Error stack overflow or erroneous
--            memory access, Error detected at ...:11:4 (the if statement)
--  Expected: compiles (it does with "if" instead of "elsif").

procedure Crash_Elsif_Declare_Expr_Stack_Overflow is
   type Leaf is record
      K : Integer := 0;
   end record;
   subtype OLeaf is null or Leaf;
   GL : OLeaf;
   B  : Boolean := False;
   function Leaf_K (L : OLeaf) return Integer is
     (if L = null then -1 else L.K);
begin
   if B then
      null;
   elsif 1 <= (declare C : constant OLeaf := GL; begin Leaf_K (C)) then
      null;
   end if;
end Crash_Elsif_Declare_Expr_Stack_Overflow;
