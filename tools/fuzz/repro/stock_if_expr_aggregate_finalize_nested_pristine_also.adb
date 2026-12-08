--  Control for fuzz seeds 3003775 and 4011261 (review 11: ASan
--  stack-use-after-scope in vrecDF <- holderDF <- holderFD, at
--  case ((if ... then F1 (Holder'(others => <>)) else ...)) mod 3 is),
--  the nested form of stock_if_expr_aggregate_finalize_pristine_also.adb:
--  the temporary of the aggregate, declared in the actions of the if
--  expression, is finalized by the deep finalize procedures of its type
--  (Holder, then its component of type VRec) after its storage has ended.
--  No optional object, built by the pristine compiler:
--  gnatmake -q -f -g stock_if_expr_aggregate_finalize_nested_pristine_also.adb \
--    -cargs -fsanitize=address -Bgcc/pristine/ \
--    -largs -fsanitize=address
--  ./stock_if_expr_aggregate_finalize_nested_pristine_also
--  -> ERROR: AddressSanitizer: stack-use-after-scope, frames #0 ...vrecDF,
--     #1 ...holderDF, #2 ...holderFD, #3 the main program at the case
--     statement (line 41).
--  run.py records it as known stock_aggr_finalize_<v> (the classifier
--  accepts any number of deep finalize frames, DF/FD with .constprop/.isra
--  suffixes at -O2, before the frame of the source line).
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Stock_If_Expr_Aggregate_Finalize_Nested_Pristine_Also is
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
   type Holder is record
      Cnt : Integer := 0;
      R   : VRec;
   end record;
   function F1 (H : Holder; S : String) return Integer is (H.Cnt + S'Length);
   B : Boolean := True;
   S : String := "abcd";
begin
   case ((if B then F1 (Holder'(others => <>), S (2 .. 3)) else 2)) mod 3 is
      when 0 => Put_Line ("zero");
      when others => Put_Line ("other");
   end case;
end Stock_If_Expr_Aggregate_Finalize_Nested_Pristine_Also;
