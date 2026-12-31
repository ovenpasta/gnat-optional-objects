package body Opt_Scalar_Inline_P is
   function Value (X : null or Integer) return Integer is
   begin
      return X;
   end Value;

   function Opt (X : Integer) return null or Integer is
   begin
      if X = 0 then
         return null;
      end if;
      return X;
   end Opt;

   function Is_3 (X : null or Integer) return Boolean is
   begin
      return X = 3;
   end Is_3;

   function Comp (X : Rec) return Integer is
   begin
      return X.X;
   end Comp;

   function Nulls (X : Rec) return Boolean is
   begin
      return X.X = null and then X.Z = null;
   end Nulls;

   function Global return Integer is
   begin
      return G;
   end Global;

   function Global_R return Integer is
   begin
      return GR.A;
   end Global_R;

   function Whole (X : null or R) return R is
   begin
      return X;
   end Whole;

   function Image (X : null or Integer) return String is
      S : constant String :=
        (if X = null then "null" else Integer'Image (Value (X)));
   begin
      return S;
   end Image;

   function Plain (X : Integer) return Integer is
   begin
      return X;
   end Plain;

   procedure Swap_Null (X : in out null or Integer; Y : Integer) is
   begin
      if X = Y then
         X := null;
      else
         X := Y;
      end if;
   end Swap_Null;

   procedure Reset (X : in out Rec) is
   begin
      X.X := null;
      X.Z := null;
   end Reset;
end Opt_Scalar_Inline_P;
