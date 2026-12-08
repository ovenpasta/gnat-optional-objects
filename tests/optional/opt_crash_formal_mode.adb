--  Review 8 (item 4): -gnatd.F (GNATprove mode) crashed in the resolution
--  of an aggregate (Storage_Error): the expansion of that mode does not
--  make the optional wrappers. Null inclusions are now rejected there.

procedure Opt_Crash_Formal_Mode is
   type Arr is array (Positive range <>) of Integer;
   X : null or Arr;
   function Filter_Even (A : null or Arr) return null or Arr is (A);
begin
   X := Filter_Even (Arr'(1, 3, 5));
end Opt_Crash_Formal_Mode;

--  TEST: error -gnatX0 -gnatd.F
--  EXPECT: null inclusion is not supported in formal verification mode
