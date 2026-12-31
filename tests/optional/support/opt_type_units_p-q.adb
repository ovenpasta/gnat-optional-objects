separate (Opt_Type_Units_P)
procedure Q (X : in out N) is
   type K is null or (A, B);
   Y : K := A;
begin
   if Y = A and VZ = 9 then X := 1; end if;
end Q;
