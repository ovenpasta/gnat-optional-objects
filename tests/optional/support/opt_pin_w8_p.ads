package Opt_Pin_W8_P is
   type Node is record
      Data : Integer := 0;
      S    : String (1 .. 64) := (others => 's');
   end record;
   function "=" (L, R : Node) return Boolean;
   type Holder is record
      O : null or Node;
   end record;
   O1, O2 : null or Node;
end Opt_Pin_W8_P;
