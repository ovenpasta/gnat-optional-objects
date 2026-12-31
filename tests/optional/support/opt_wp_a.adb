with Opt_Wp_A.Util;
package body Opt_Wp_A is
   function Go return Boolean is
      L : null or T;
      D : null or C := Green;
   begin
      Util.Set (T'(4, False), Red, P'(S => "xy"));
      L := Util.Get;
      return L = T'(4, False)
        and then Util.Get = L
        and then Util.Has_C (Red)
        and then not Util.Has_C (D);
   end Go;
end Opt_Wp_A;
