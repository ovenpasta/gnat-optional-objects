separate (Opt_Private_Scalar_Link)
procedure In_Subunit is
   use type Late.T;

   V : Late.T;
   X : null or Late.T;
   Y : null or Late.T := null;
begin
   if X = null and then Y = null then
      X := V;
      Y := X;
      Put_Line (if Y = V then "subunit ok" else "subunit WRONG");
   end if;
end In_Subunit;
