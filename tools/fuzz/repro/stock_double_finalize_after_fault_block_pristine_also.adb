--  Control for fuzz seed 5401498 (review 11; DOUBLE FINALIZE printed before
--  the "finalize/adjust raised exception" message): the shape of
--  stock_double_finalize_after_fault_pristine_also.adb with the target in a
--  block nested in the procedure whose handler reports the exception. The
--  Finalize of the old value of the target B6 raises (fault injection,
--  RM 7.6.1(14-16): Program_Error), B6 is left in the finalized state and
--  finalized again when the block is left by the exception, before the
--  handler of P1 prints the message. No optional object, pristine compiler:
--  gnatmake -q -f -gnat2022 stock_double_finalize_after_fault_block_pristine_also.adb \
--    -cargs -Bgcc/pristine/
--  ./stock_double_finalize_after_fault_block_pristine_also
--  -> DOUBLE FINALIZE / PE in P1: ... finalize/adjust raised exception
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
with Ada.Finalization;
procedure Stock_Double_Finalize_After_Fault_Block_Pristine_Also is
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
         if Fin_Fault > 0 then
            Fin_Fault := Fin_Fault - 1;
         end if;
      end Finalize;
   end Pay;
   type Leaf is record
      K : Integer := 0;
      P : Pay.Ctl;
   end record;
   procedure P1 is
   begin
      declare
         B6 : Leaf;
      begin
         Pay.Fin_Fault := 0;
         B6 := (B6 with delta K => 5);
      end;
   exception
      when E : Program_Error => Put_Line ("PE in P1: " & Exception_Message (E));
   end P1;
begin
   P1;
end Stock_Double_Finalize_After_Fault_Block_Pristine_Also;
