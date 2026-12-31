package body Opt_Gp_Wrap is

   package I is new Opt_Gp_G (7);

   procedure Run
     (N : null or Integer; C : null or Color;
      S : null or String; P : null or Point) is
   begin
      I.Put_N (N);
      I.Put_C (C);
      I.Put_S (S);
      I.Put_P (P);
   end Run;

   function Last_S return null or String is (I.Get_S);

end Opt_Gp_Wrap;
