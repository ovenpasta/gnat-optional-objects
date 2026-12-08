package body Opt_Xu_Types.Kids is
   function Mk (I : Integer; T : String) return Box is
   begin
      return (R => Rec'(I, "box"),
              N => Node'(I, Next => Node'(I + 1, null)),
              T => T);
   end Mk;
end Opt_Xu_Types.Kids;
