--  Control (stock GNAT 16.1, no optional object):
--  gcc -Bgcc/pristine/ -c -gnat2022 -g -O0 stock_short_circuit_declx_finalize_pristine_also.adb
--  gnatbind -x stock_short_circuit_declx_finalize_pristine_also.ali
--  gnatlink stock_short_circuit_declx_finalize_pristine_also.ali
--  ./stock_short_circuit_declx_finalize_pristine_also
--  Actual:   " 777", "it 1", raised STORAGE_ERROR : stack overflow or
--            erroneous memory access (also with -gnatp; also with an if
--            statement or "while not B or else (declare ...)")
--  Expected: " 777", "it 1", "it 2", "it 3", "end"
--  The master node of the constant C of the declare expression is declared
--  and initialized in the actions of the right operand of "and then"; its
--  Finalize_Object is placed after the exit statement and runs although B
--  is False and the right operand was not evaluated, on the stack garbage
--  left by Dirty.  Fuzz seed 7203108 (mismatch_a0_p0: exit when ... and
--  then ((declare C14 : constant OLeaf := A0.T.Left.Right.L; begin Leaf_K
--  (C14)) in 2 .. 4)): see crash_short_circuit_declx_optional_gnatp.adb;
--  with the interference check on, the condition is evaluated in a block
--  whose master node is initialized first, so only -gnatp and pragma
--  Suppress builds show it (run.py stock_short_circuit_declx_p0).
with Ada.Finalization;
with Ada.Text_IO; use Ada.Text_IO;
procedure Stock_Short_Circuit_Declx_Finalize_Pristine_Also is
   type Ctl is new Ada.Finalization.Controlled with record
      Magic : Integer := 1234;
   end record;
   overriding procedure Finalize (C : in out Ctl);
   overriding procedure Finalize (C : in out Ctl) is
   begin
      if C.Magic /= 1234 then
         Put_Line ("FINALIZE of garbage" & C.Magic'Image);
      end if;
      C.Magic := 0;
   end Finalize;
   G : Ctl;
   B : Boolean := False;
   function Get (C : Ctl) return Integer is (C.Magic);
   procedure Dirty is
      A : array (1 .. 100) of Integer := (others => 777);
   begin
      Put_Line (A (5)'Image);
   end Dirty;
   procedure P is
   begin
      for I in 1 .. 3 loop
         Put_Line ("it" & I'Image);
         exit when B and then (declare C : constant Ctl := G; begin Get (C)) in 2 .. 4;
      end loop;
   end P;
begin
   Dirty;
   P;
   Put_Line ("end");
end Stock_Short_Circuit_Declx_Finalize_Pristine_Also;
