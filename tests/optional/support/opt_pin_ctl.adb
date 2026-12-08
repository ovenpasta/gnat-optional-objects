with Ada.Text_IO;
package body Opt_Pin_Ctl is
   procedure Initialize (X : in out C) is
   begin
      if Fail_Init_At = 0 then Fail_Init_At := -1; raise Boom; end if;
      if Fail_Init_At > 0 then Fail_Init_At := Fail_Init_At - 1; end if;
      Live := Live + 1;
   end Initialize;
   procedure Adjust (X : in out C) is
   begin
      Adj_Count := Adj_Count + 1;
      if Fail_Adjust_At = 0 then Fail_Adjust_At := -1; X.Magic := 16#DEAD#; raise Boom; end if;
      if Fail_Adjust_At > 0 then Fail_Adjust_At := Fail_Adjust_At - 1; end if;
      Live := Live + 1;
   end Adjust;
   procedure Finalize (X : in out C) is
   begin
      Fin_Count := Fin_Count + 1;
      if Fail_Fin_At = 0 then
         Fail_Fin_At := -1;
         if X.Magic = 16#C0FFEE# then Live := Live - 1; X.Magic := 16#F1F1#; end if;
         raise Boom;
      end if;
      if Fail_Fin_At > 0 then Fail_Fin_At := Fail_Fin_At - 1; end if;
      if X.Magic = 16#C0FFEE# then
         Live := Live - 1;
         X.Magic := 16#F1F1#;
      elsif X.Magic = 16#F1F1# then
         Ada.Text_IO.Put_Line ("DOUBLE FINALIZE of " & X.Id'Image);
      elsif X.Magic /= 16#DEAD# then
         Ada.Text_IO.Put_Line ("FINALIZE of garbage" & X.Magic'Image);
      end if;
   end Finalize;
end Opt_Pin_Ctl;
