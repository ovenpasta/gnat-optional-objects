separate (Opt_Private_Scalar_Pkg.Child)
function Test return Boolean is
   X, Y : F;
   Z    : P := P4;
   OK   : Boolean := X = Y and then P (X) = null;
begin
   Z := Z + 1;
   X := F (Z);
   Y := F (No_P);
   OK := OK and then X /= Y and then P (X) = 5 and then Y'Image = "NULL";
   Z := null;

   --  The inherited operations take F, which includes null

   Clear (X);
   OK := OK and then X = Y and then P (X) = Z;
   X := To_P (7);
   Swap (X, Y);
   return OK and then P (Y) = 7 and then Same (X, F (Z));
end Test;
