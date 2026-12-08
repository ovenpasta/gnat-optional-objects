--  Control for asan_declare_expr_const_in_aggregate.adb: stock GNAT 16.1,
--  controlled constant of a declare expression inside an aggregate:
--  gcc -Bgcc/pristine/ -c -gnat2022 -g -O0 -fsanitize=address asan_declare_expr_const_in_aggregate_pristine_also.adb
--  gnatbind -x asan_declare_expr_const_in_aggregate_pristine_also.ali
--  gnatlink asan_declare_expr_const_in_aggregate_pristine_also.ali -fsanitize=address
--  ./asan_declare_expr_const_in_aggregate_pristine_also
--  -> ERROR: AddressSanitizer: stack-use-after-scope (Finalize of the
--     constant runs after its scope ended). Pre-existing upstream bug.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Asan_Declare_Expr_Const_In_Aggregate_Pristine_Also is
   type Ctl is new Ada.Finalization.Controlled with record
      K : Integer := 0;
   end record;
   overriding procedure Finalize (C : in out Ctl);
   overriding procedure Finalize (C : in out Ctl) is
   begin
      C.K := -1;
   end Finalize;
   type Holder is record
      Cnt : Integer := 0;
      C   : Ctl;
   end record;
   G : Ctl;
   function Get (C : Ctl) return Integer is (C.K);
   procedure P1 (H : Holder) is
   begin
      Put_Line (H.Cnt'Image);
   end P1;
begin
   G.K := 5;
   P1 (Holder'(Cnt => (declare C : constant Ctl := G; begin Get (C)), C => <>));
end Asan_Declare_Expr_Const_In_Aggregate_Pristine_Also;
