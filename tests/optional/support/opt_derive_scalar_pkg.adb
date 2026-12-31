package body Opt_Derive_Scalar_Pkg is
   procedure Test (Bad : in out Natural) is
      R : Rec;
      X : D := 7;
   begin
      if not Is_Empty (R) or else not Is_Empty (Make (No_D))
        or else Is_Empty (Make (X)) or else Twice (X) /= 14
        or else Twice (No_D) /= null
      then
         Bad := Bad + 1;
      end if;

      begin
         X := 400;
         X := Twice (X);
         Bad := Bad + 1;
      exception
         when Constraint_Error => null;
      end;

      begin
         X := 101;
         R := Make (X);
         Bad := Bad + 1;
      exception
         when Constraint_Error => null;
      end;
   end Test;
end Opt_Derive_Scalar_Pkg;
