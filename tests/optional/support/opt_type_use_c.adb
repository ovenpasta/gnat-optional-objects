--  The use clauses of the context of the declaration apply here

with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Type_Use_C is
   E1 : Opt_Type_Use_P.E := High;
   procedure Test is separate;
end Opt_Type_Use_C;
