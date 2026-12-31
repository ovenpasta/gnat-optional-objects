separate (Opt_Type_Use_C)
procedure Test is
   N : Opt_Type_Use_P.NI := 5;
begin
   A := A + 1;
   Put_Line (Boolean'Image (A = 4 and then E1 = High and then B
     and then N < 6 and then N - 1 = null));
end Test;
