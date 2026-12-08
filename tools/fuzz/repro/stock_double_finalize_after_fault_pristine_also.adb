--  Control for fuzz seed 550316 (DOUBLE FINALIZE after a fault injected in
--  Finalize, also with the check suppressed): no optional object, pristine
--  compiler:
--  gnatmake -q -f -gnat2022 stock_double_finalize_after_fault_pristine_also.adb \
--    -cargs -Bgcc/pristine/
--  ./stock_double_finalize_after_fault_pristine_also
--  -> PE in P2 / DOUBLE FINALIZE: the Finalize of the old value of the
--  target L22 raises (bounded error, RM 7.6.1(14-16): Program_Error), the
--  target is left with its finalized old value, and it is finalized again
--  when P2 is left. run.py records this as a known stock problem when the
--  DOUBLE FINALIZE follows a "finalize/adjust raised exception" in the same
--  phase.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Stock_Double_Finalize_After_Fault_Pristine_Also is
   package Pay is
      Fin_Fault : Integer := -1;
      Boom : exception;
      type Ctl is new Ada.Finalization.Controlled with record
         Magic : Integer := 16#C0FFEE#;
      end record;
      overriding procedure Finalize (C : in out Ctl);
   end Pay;
   package body Pay is
      procedure Finalize (C : in out Ctl) is
      begin
         if C.Magic = 16#F1F1# then
            Put_Line ("DOUBLE FINALIZE");
         end if;
         C.Magic := 16#F1F1#;
         if Fin_Fault = 0 then
            Fin_Fault := -1;
            raise Boom;
         end if;
      end Finalize;
   end Pay;
   type Leaf is record
      K : Integer := 0;
      P : Pay.Ctl;
   end record;
   function Sz return Integer is (3);
   procedure P2 is
      L22 : Leaf;
   begin
      Pay.Fin_Fault := 0;
      L22 := (L22 with delta K => Sz);
   exception
      when E : Program_Error => Put_Line ("PE in P2");
   end P2;
begin
   P2;
end Stock_Double_Finalize_After_Fault_Pristine_Also;
