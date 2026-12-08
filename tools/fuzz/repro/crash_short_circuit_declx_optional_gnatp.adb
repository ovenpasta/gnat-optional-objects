--  Command: gcc -c -gnatX0 -g -O0 -gnatp crash_short_circuit_declx_optional_gnatp.adb
--           gnatbind -x crash_short_circuit_declx_optional_gnatp.ali
--           gnatlink crash_short_circuit_declx_optional_gnatp.ali
--  Actual:   " 777", "it 1", raised STORAGE_ERROR : stack overflow or
--            erroneous memory access (in leafNIFD, called after the exit
--            statement)
--  Expected: " 777", "it 1", "it 2", "it 3", "end" (as without -gnatp)
--  Fuzz seed 7203108 (mismatch_a0_p0).  Stock GNAT 16.1 bug, control
--  stock_short_circuit_declx_finalize_pristine_also.adb: the constant of a
--  declare expression in the right operand of "and then" is finalized
--  although that operand was not evaluated.  With the interference check
--  on (no -gnatp) the condition is evaluated in a block made for the pins
--  whose master node is initialized before it, and the run is correct.
with Ada.Text_IO; use Ada.Text_IO;
procedure Crash_Short_Circuit_Declx_Optional_Gnatp is
   type Leaf is record
      K : Integer := 0;
   end record;
   subtype OLeaf is null or Leaf;
   type Node is record
      L : OLeaf;
      Left : null or Node;
   end record;
   type Holder is record
      T : null or Node;
   end record;
   function Leaf_K (L : OLeaf) return Integer is
     (if L = null then -1 else L.K);
   procedure Dirty is
      A : array (1 .. 100) of Integer := (others => 777);
   begin
      Put_Line (A (5)'Image);
   end Dirty;
   procedure P (A0 : Holder) is
   begin
      for I in 1 .. 3 loop
         Put_Line ("it" & I'Image);
         exit when A0.T /= null and then ((declare C : constant OLeaf := A0.T.L; begin Leaf_K (C)) in 2 .. 4);
      end loop;
   end P;
begin
   Dirty;
   P (Holder'(others => <>));
   Put_Line ("end");
end Crash_Short_Circuit_Declx_Optional_Gnatp;
