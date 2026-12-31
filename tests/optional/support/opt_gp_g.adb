with Ada.Text_IO; use Ada.Text_IO;

package body Opt_Gp_G is

   function Image_N (X : null or Integer) return String is
     (if X = null then "null" else Integer'Image (X));

   function Image_C (X : null or Color) return String;

   function Image_S (X : null or String) return String is
     (if X = null then "null" else X);

   function Image_P (X : null or Point) return String is
     (if X = null then "null"
      else Integer'Image (X.X) & Integer'Image (X.Y));

   procedure Show (What, Val : String);

   procedure Show (What, Val : String) is
   begin
      Put_Line (Integer'Image (Id) & " " & What & " " & Val);
   end Show;

   function Image_C (X : null or Color) return String is
   begin
      if X = null then
         return "null";
      end if;
      return Color'Image (X);
   end Image_C;

   procedure Put_N (X : null or Integer := null) is
   begin
      Show ("n", Image_N (X));
      Vn := X;
   end Put_N;

   procedure Put_C (X : null or Color := null) is
   begin
      Show ("c", Image_C (X));
      Vc := X;
   end Put_C;

   procedure Put_S (X : null or String := null) is
   begin
      Show ("s", Image_S (X));
      Vs := X;
   end Put_S;

   procedure Put_P (X : null or Point := null) is
   begin
      Show ("p", Image_P (X));
      Vp := X;
   end Put_P;

   function Get_N return null or Integer is (Vn);
   function Get_C return null or Color is (Vc);
   function Get_S return null or String is (Vs);

   function Get_P return null or Point is
   begin
      return Vp;
   end Get_P;

   procedure Copy_All (R : in out Rec) is
      Old : constant Rec := R;
      Ln  : constant null or Integer := Kn;
      Ls  : null or String := Ks;
   begin
      R := (N => Vn, C => Vc, S => Vs, P => Vp);
      Show ("const", Image_N (Ln) & " " & Image_S (Ls));
      Show ("old", Image_N (Old.N) & " " & Image_C (Old.C) & " "
            & Image_S (Old.S) & " " & Image_P (Old.P));
   end Copy_All;

end Opt_Gp_G;
