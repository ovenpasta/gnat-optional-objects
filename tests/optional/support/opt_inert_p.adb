package body Opt_Inert_P is
   procedure Color_Image
     (Buffer : in out Ada.Strings.Text_Buffers.Root_Buffer_Type'Class;
      Arg    : Color) is
   begin
      X := null;
      Buffer.Put (if Arg = Red then "RED" else "GREEN");
   end Color_Image;

   function Default_V return Integer is
   begin
      if Armed then
         Armed := False;
         Y := null;
      end if;
      return 0;
   end Default_V;
end Opt_Inert_P;
