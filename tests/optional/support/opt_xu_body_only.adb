with Opt_Xu_Types; use Opt_Xu_Types;

package body Opt_Xu_Body_Only is
   Loc : null or Arr := Arr'(1, 2, 3);
   Txt : null or String := "body";

   function Run return String is
      L2 : null or Arr := Loc;
      T  : constant String := Txt;
   begin
      L2 (1) := 10;
      return T & Loc (1)'Image & L2 (1)'Image
        & " " & Boolean'Image (L2 = Loc);
   end Run;
end Opt_Xu_Body_Only;
