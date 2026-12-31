--  The optional types too large (or not aligned enough) for the target to
--  access them atomically are rejected, as records are

procedure Opt_Scalar_Atomic_Reject is
   type Arr is array (1 .. 3) of null or Integer with Atomic_Components;
   A : null or Boolean with Atomic;
   B : null or Integer with Atomic;
   C : null or Long_Long_Integer with Atomic;
   D : null or Long_Float with Volatile_Full_Access;
begin
   A := null;
   B := null;
   C := null;
   D := null;
end Opt_Scalar_Atomic_Reject;

--  TEST: error -gnatX0
--  EXPECT: atomic access to component of "Arr" cannot be guaranteed
--  EXPECT: atomic access to "C" cannot be guaranteed
--  EXPECT: volatile full access to "D" cannot be guaranteed
--  ERRORS: 3
