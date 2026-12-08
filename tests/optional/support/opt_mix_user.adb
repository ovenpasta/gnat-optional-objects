pragma Suppress (Interference_Check);

package body Opt_Mix_User is
   procedure Copy_Twice is
      P : Pair;
   begin
      P.A := H;
      P.B := P.A;
      P.A := null;
      P := (A => null, B => null);
   end Copy_Twice;
end Opt_Mix_User;
