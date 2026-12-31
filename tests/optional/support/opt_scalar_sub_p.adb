package body Opt_Scalar_Sub_P is
   function Id (X : Integer) return Integer is (X);
   function Get (X : null or Integer) return null or Positive is
   begin
      return X;
   end Get;
   procedure Set (X : out null or Integer; To : null or Integer) is
   begin
      X := To;
   end Set;
   package body Gen is
      procedure Put (X : null or Integer) is
      begin
         V := Conv (X);
      end Put;
   end Gen;
   package body Gen_Low is
      procedure Put (X : null or Integer) is
         Y : null or From_Low := X;
      begin
         V := Y;
         W := X;
      end Put;
   end Gen_Low;
end Opt_Scalar_Sub_P;
