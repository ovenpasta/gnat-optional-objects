--  Control: gcc -Bgcc/pristine/ -c -gnatX0 crash_trans_8764_pristine_gnatX0_also.adb
--  -> GNAT BUG DETECTED ... trans.cc:8764 (stock GNAT 16.1, -gnatX0 only;
--  compiles without -gnatX0).

with Ada.Finalization;
procedure Crash_Trans_8764_Pristine_GnatX0_Also is
   type Ctl is new Ada.Finalization.Controlled with null record;
   type Leaf is record
      P : Ctl;
   end record;
   type Vec is array (Positive range <>) of Integer;
   type Acc is access Vec;
   G : Acc := new Vec'(1, 2, 3);
   X : Integer;
   function F1 (A : Leaf) return Integer is (1);
begin
   X := (case G (1) is
           when 0      => F1 (Leaf'(P => <>)),
           when others => 2);
end Crash_Trans_8764_Pristine_GnatX0_Also;
