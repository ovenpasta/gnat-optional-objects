package body Opt_Li_G is
   procedure Set (V : E; K : Integer) is
      N : Opt_Li_Types.Str;
   begin
      X := Opt_Li_Other.S'(C => K);
      Y := Opt_Li_Types.R'(C => K + 1);
      Z := V;
      N := String'("s" & K'Image);
      A := N;
   end Set;
   function Image return String is
     (if X = null then "null"
      else X.C'Image & Y.C'Image & " " & A
           & Boolean'Image (Z = null));
end Opt_Li_G;
