package body Opt_Gm_Gen is

   function Push (L : null or Node; X : E) return Node is
      V : Opt_E := X;
   begin
      return (V => V'Move, Next => L);
   end Push;

   function Image (L : null or Node) return String is
     (if L = null then ""
      elsif L.V = null then "- " & Image (L.Next)
      else Img (L.V) & " " & Image (L.Next));

   function First (L : Node) return null or E is (L.V);

   procedure Set_First (L : in out Node; X : null or E) is
   begin
      L.V := X;
   end Set_First;

   function Length (L : null or Node) return Natural is
     (if L = null then 0 else 1 + Length (L.Next));

end Opt_Gm_Gen;
