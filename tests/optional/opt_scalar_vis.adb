--  Visibility of the predefined equality of optional types: it needs no use
--  clause, but it does not make an equality ambiguous that has another
--  visible interpretation

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Scalar_Vis_P;
procedure Opt_Scalar_Vis is
   package P renames Opt_Scalar_Vis_P;
   A, B : null or P.T;
   E    : P.Rec;

   generic
      type G is private;
   package Gen is
      procedure Run;
   end Gen;

   procedure Check (Name : String; Value, Expected : Boolean) is
   begin
      if Value /= Expected then
         Put_Line ("wrong: " & Name);
      end if;
   end Check;

   package body Gen is
      use type P.R;
      procedure Run is
      begin
         Check ("gen FR = FR", P.FR = P.FR, True);
         Check ("gen FR /= FR", P.FR /= P.FR, False);
         Check ("gen FI = 4", P.FI = 4, True);
         Check ("gen X = Y", P.X = P.Y, True);
      end Run;
   end Gen;

   package Inst is new Gen (Integer);

begin
   --  Without use clause

   Check ("X = Y", P.X = P.Y, True);
   Check ("X /= Y", P.X /= P.Y, False);
   Check ("X = null", P.X = null, False);
   Check ("null /= X", null /= P.X, True);
   Check ("Get = null", P.Get = null, False);
   Check ("Get = X", P.Get = P.X, True);
   Check ("A = B", A = B, True);
   Check ("""="" (X, Y)", "=" (P.X, P.Y), True);
   Check ("""/="" (X, Y)", "/=" (P.X, P.Y), False);
   Check ("""="" (X, null)", "=" (P.X, null), False);
   Check ("VR = VR", P.VR = P.VR, True);
   Check ("FI = FI", P.FI = P.FI, True);
   Check ("FI /= FI", P.FI /= P.FI, False);
   Check ("""="" (FI, FI)", "=" (P.FI, P.FI), True);

   --  The component and the value of a type visible with use type only

   declare
      use type P.T;
      use type P.R;
      use type P.U;
      use type P.Acc;
   begin
      Check ("A = X", A = P.X, False);
      Check ("A = B, use type", A = B, True);
      Check ("X = Get", P.X = P.Get, True);
      Check ("X /= Get", P.X /= P.Get, False);
      Check ("Get = 3", P.Get = 3, True);
      Check ("3 /= Get", 3 /= P.Get, False);
      Check ("E.V = 4", E.V = 4, True);
      Check ("E.V = X", E.V = P.X, False);
      Check ("FT = FT", P.FT = P.FT, True);
      Check ("FT /= FT", P.FT /= P.FT, False);
      Check ("FR = FR", P.FR = P.FR, True);
      Check ("FR /= FR", P.FR /= P.FR, False);
      Check ("""="" (FR, FR)", "=" (P.FR, P.FR), True);
      Check ("FA = null", P.FA = null, False);
      Check ("FA /= null", P.FA /= null, True);

      --  The user-defined equality of U (4 = 5), not that of null or U

      Check ("FU = FU", P.FU = P.FU, False);
      Check ("FU /= FU", P.FU /= P.FU, True);
      Check ("""="" (FU, FU)", "=" (P.FU, P.FU), False);

      --  An optional object and an overloaded function: the one that returns
      --  an optional object (null), which needs no conversion

      Check ("VR = FR", P.VR = P.FR, False);
      Check ("FR = VR", P.FR = P.VR, False);
      Check ("FR /= VR", P.FR /= P.VR, True);
      Check ("FT = X", P.FT = P.X, False);

      --  Only the optional type can be compared with null

      Check ("FT = null", P.FT = null, True);
      Check ("FR = null", P.FR = null, True);
   end;

   Inst.Run;
   Put_Line ("done");
end Opt_Scalar_Vis;

--  TEST: run -gnatX0
--  WITH: support/opt_scalar_vis_p.ads support/opt_scalar_vis_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_scalar_vis_p.ads support/opt_scalar_vis_p.adb
--  OUTPUT: done

--  TEST: run -gnatX0 -gnatVa
--  WITH: support/opt_scalar_vis_p.ads support/opt_scalar_vis_p.adb
--  OUTPUT: done
