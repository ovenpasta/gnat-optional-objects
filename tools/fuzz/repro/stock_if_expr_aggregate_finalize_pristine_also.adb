--  Control for fuzz seed 1008719 (ASan stack-use-after-scope in the deep
--  finalization of a record type, at a case statement whose selector is an
--  if expression with an aggregate of a controlled type as an actual): no
--  optional object, pristine compiler:
--  gnatmake -q -f -g stock_if_expr_aggregate_finalize_pristine_also.adb \
--    -cargs -fsanitize=address -Bgcc/pristine/ \
--    -largs -fsanitize=address
--  ./stock_if_expr_aggregate_finalize_pristine_also
--  -> ERROR: AddressSanitizer: stack-use-after-scope (the temporary of the
--     aggregate, declared in the actions of the if expression, is finalized
--     by the enclosing scope after its storage has ended), the same defect
--     as asan_declare_expr_const_in_aggregate_pristine_also.adb.
--  run.py records it as known_stock_aggr_finalize_<v>.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Stock_If_Expr_Aggregate_Finalize_Pristine_Also is
   type Ctl is new Ada.Finalization.Controlled with record
      K : Integer := 0;
   end record;
   type Kind is (KA, KB);
   type VRec (D : Kind := KA) is record
      K : Integer := 0;
      case D is
         when KA => C : Ctl;
         when KB => N : Integer := 0;
      end case;
   end record;
   function F1 (R : VRec) return Integer is (R.K);
   B : Boolean := True;
   X : Integer := 3;
begin
   case ((if B then F1 (VRec'(D => KA, K => X, C => (Ada.Finalization.Controlled with K => 1))) else 2)) mod 3 is
      when 0 => Put_Line ("zero");
      when others => Put_Line ("other");
   end case;
end Stock_If_Expr_Aggregate_Finalize_Pristine_Also;
