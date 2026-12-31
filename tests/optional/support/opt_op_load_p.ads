--  Operators of the predefined types, with and without null, for the tests
--  of the run-time units loaded on demand (opt_op_load*.adb)

package Opt_Op_Load_P is
   function "+" (L, R : null or Integer) return null or Integer is (50);
   function "-" (L, R : null or Integer) return null or Integer is (51);
   function "*" (L, R : null or Integer) return null or Integer is (52);
   function "**" (L, R : null or Integer) return null or Integer is (53);
   function "<" (L, R : null or Integer) return Boolean is (False);
   function "-" (L, R : Long_Integer) return Long_Integer is (54);
   function "not" (L : null or Boolean) return null or Boolean is (L);
   function "and" (L, R : null or Boolean) return null or Boolean is (L);
   function "&" (L, R : null or String) return null or String is (L);
end Opt_Op_Load_P;
