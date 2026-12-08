--  Control for crash_trans_7240_ext_return_qualified_if.adb: no optional,
--  stock GNAT 16.1 also crashes:
--  gcc -Bgcc/pristine/ -c crash_trans_7240_pristine_also.adb
--  -> GNAT BUG DETECTED ... trans.cc:7240

with Ada.Finalization;
procedure Crash_Trans_7240_Pristine_Also is
   type Ctl is new Ada.Finalization.Controlled with null record;
   type Leaf is record
      K : Integer := 0;
      P : Ctl;
   end record;
   B : Boolean := True;
   function F return Leaf is
   begin
      return R : Leaf := Leaf'(if B then Leaf'(K => 1, others => <>) else Leaf'(others => <>)) do
         null;
      end return;
   end F;
   X : Leaf;
begin
   X := F;
end Crash_Trans_7240_Pristine_Also;
