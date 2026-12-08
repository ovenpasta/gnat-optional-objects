--  Control: gcc -Bgcc/pristine/ -c -gnat2022 crash_elsif_declare_expr_pristine_also.adb
--  -> GNAT BUG DETECTED ... Storage_Error stack overflow (stock GNAT 16.1)

with Ada.Finalization;
procedure Crash_Elsif_Declare_Expr_Pristine_Also is
   type Ctl is new Ada.Finalization.Controlled with record
      K : Integer := 0;
   end record;
   G : Ctl;
   B : Boolean := False;
   function Get (C : Ctl) return Integer is (C.K);
begin
   if B then
      null;
   elsif 1 <= (declare C : constant Ctl := G; begin Get (C)) then
      null;
   end if;
end Crash_Elsif_Declare_Expr_Pristine_Also;
