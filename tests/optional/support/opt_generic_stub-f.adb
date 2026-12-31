separate (Opt_Generic_Stub)
function F return Boolean is
   U : null or M;
   K : null or D;
begin
   if U /= null or else K /= null then
      return False;
   end if;
   U := M'(S => "xyz");
   K := 7;
   return U = M'(S => "xyz") and then K = 7;
end F;
