--  Control (fuzz campaign of review 9, seeds 149, 597): stock GNAT 16.1,
--  no optional object: a declare expression with a controlled constant in
--  an elsif condition makes the compiler fail (reported at the "if"):
--  gcc -Bgcc/pristine/ -c -gnat2022 stock_elsif_declare_expr_pristine_also.adb
--  -> GNAT BUG DETECTED ... Storage_Error stack overflow or erroneous
--     memory access, Error detected at ...:14:4
--  The same with a constant of type "null or T". Pre-existing upstream bug.
with Ada.Finalization;
procedure Stock_Elsif_Declare_Expr_Pristine_Also is
   type Ctl is new Ada.Finalization.Controlled with record
      K : Integer := 0;
   end record;
   function Get (C : Ctl) return Integer is (C.K);
   type R is record
      C : Ctl;
   end record;
   X : R;
   B : Boolean := False;
   N : Integer := 0;
begin
   if B then
      N := 1;
   elsif (declare C31 : constant Ctl := X.C; begin Get (C31)) >= 0 then
      N := 2;
   end if;
end Stock_Elsif_Declare_Expr_Pristine_Also;
