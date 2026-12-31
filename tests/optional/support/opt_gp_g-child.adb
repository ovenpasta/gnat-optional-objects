package body Opt_Gp_G.Child is

   procedure Forward
     (N : null or Integer; C : null or Color;
      S : null or String; P : null or Point) is
   begin
      Put_N (N);
      Put_C (C);
      Put_S (S);
      Put_P (P);
   end Forward;

   function Both return Rec is
     (N => Get_N, C => Get_C, S => Get_S, P => Get_P);

end Opt_Gp_G.Child;
