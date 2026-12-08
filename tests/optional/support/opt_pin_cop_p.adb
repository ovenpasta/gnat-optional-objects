package body Opt_Pin_Cop_P is
   procedure Reset is
   begin
      Y := R'(N => 100_000, D => Big, A => (others => 5),
              C => Inner'(K => 7), B => (others => 9));
   end Reset;

   procedure Nuke is
   begin
      case MMode is
         when 0 => Y := null;
         when others =>
            Y := R'(N => 1, D => Small, A => (others => 1), C => null);
      end case;
   end Nuke;

   function Make return Ctl is
   begin
      Nuke;
      return (Ada.Finalization.Controlled with I => 1);
   end Make;

   function Nuke_Str return String is
   begin
      Nuke;
      return "abc";
   end Nuke_Str;

   function Nuke_Rec return Rec2 is
   begin
      Nuke;
      return (others => <>);
   end Nuke_Rec;

   function Nuke_Int return Integer is
   begin
      Nuke;
      return 1;
   end Nuke_Int;
end Opt_Pin_Cop_P;
