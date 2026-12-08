--  Fuzzer finding (seed 28 of the first sweep, reduced by hand).
--  Compiler crash with -fsanitize=address only (also with -gnatp): a declare
--  expression with a constant of an optional type inside a case expression.
--  PRE-EXISTING upstream bug: stock GNAT 16.1 crashes the same way with a
--  controlled constant, see crash_asan_gimplify_switch_pristine_also.adb.
--
--  Command:  gcc -c -gnatX0 -fsanitize=address crash_asan_gimplify_switch_declare_expr.adb
--  Actual:   GNAT BUG DETECTED ... in gimplify_switch_expr, at gimplify.cc:3097
--  Expected: compiles (it does without -fsanitize=address).

with Ada.Text_IO; use Ada.Text_IO;
procedure Crash_Asan_Gimplify_Switch_Declare_Expr is
   type Node is record
      K    : Integer := 0;
      Left : null or Node;
   end record;
   subtype Tree is null or Node;
   GT : Tree;
   function Sz (T : Tree) return Natural is
     (if T = null then 0 else 1 + Sz (T.Left));
   function Img (I : Integer) return String is (Integer'Image (I));
   procedure Tr (S : String) is begin Put_Line (S); end Tr;
begin
   if GT /= null and then GT.Left /= null then
      Tr ("v33" & Img ((case (GT.K) mod 3 is when 0 => 8, when 1 => (declare C32 : constant Tree := GT.Left; begin Sz (C32)), when others => (GT.K + 2) mod 1000)));
   end if;
end Crash_Asan_Gimplify_Switch_Declare_Expr;
