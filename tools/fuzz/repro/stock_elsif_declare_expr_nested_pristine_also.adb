--  Control: gcc -Bgcc/pristine/ -c -gnat2022 stock_elsif_declare_expr_nested_pristine_also.adb
--  -> GNAT BUG DETECTED ... Storage_Error stack overflow or erroneous memory
--  access at line 20 (stock GNAT 16.1, no optional object): the if
--  statement with the elsif part with the declare expression is not the
--  first statement of the body, it is nested in an if statement whose
--  condition has actions (transient controlled result).  Pristine control
--  of crash_elsif_declare_expr_optional_gnatp.adb (seed 7210424).
with Ada.Finalization;
procedure Stock_Elsif_Declare_Expr_Nested_Pristine_Also is
   type Ctl is new Ada.Finalization.Controlled with record
      K : Integer := 0;
   end record;
   G : Ctl;
   B, B2 : Boolean := False;
   function Get (C : Ctl) return Integer is (C.K);
   function Mk return Ctl is (G);
   function S return String is ("ab");
begin
   if Get (Mk) = 0 then
      if B2 then
         null;
      elsif 1 <= (declare C : constant Ctl := G; begin Get (C)) then
         null;
      end if;
   end if;
end Stock_Elsif_Declare_Expr_Nested_Pristine_Also;
