with Ada.Text_IO;

package body Opt_Ctl is

   Alive : constant := 16#C0FFEE#;
   Dead  : constant := 16#F1F1#;
   Spoilt : constant := 16#DEAD#;

   ----------------
   -- Initialize --
   ----------------

   procedure Initialize (X : in out C) is
   begin
      X.Magic := Alive;
      Live := Live + 1;
   end Initialize;

   ------------
   -- Adjust --
   ------------

   procedure Adjust (X : in out C) is
   begin
      Adj_Count := Adj_Count + 1;

      if Fail_Adjust_At = 0 then
         Fail_Adjust_At := -1;
         X.Magic := Spoilt;
         raise Boom;
      elsif Fail_Adjust_At > 0 then
         Fail_Adjust_At := Fail_Adjust_At - 1;
      end if;

      X.Magic := Alive;
      Live := Live + 1;
   end Adjust;

   --------------
   -- Finalize --
   --------------

   procedure Finalize (X : in out C) is
      Fail : constant Boolean := Fail_Fin_At = 0;

   begin
      Fin_Count := Fin_Count + 1;

      if Fail_Fin_At >= 0 then
         Fail_Fin_At := Fail_Fin_At - 1;
      end if;

      if X.Magic = Alive then
         Live := Live - 1;
         X.Magic := Dead;
      elsif X.Magic = Dead then
         Errors := Errors + 1;
         Ada.Text_IO.Put_Line ("DOUBLE FINALIZATION of" & X.Id'Image);
      elsif X.Magic /= Spoilt then
         Errors := Errors + 1;
         Ada.Text_IO.Put_Line ("FINALIZATION OF GARBAGE" & X.Magic'Image);
      end if;

      if Fail then
         raise Boom;
      end if;
   end Finalize;

end Opt_Ctl;
