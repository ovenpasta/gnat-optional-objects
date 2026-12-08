package Cov_Inv_P is
   type T is private with Type_Invariant => Inv (T);
   function Inv (V : T) return Boolean;
   procedure Q (V : in out T);
   type H2 is record
      C : T;
   end record;
   Y : null or H2;
   procedure Reset_Y;
private
   type T is record
      S : String (1 .. 64) := (others => 'a');
      Armed : Boolean := False;
   end record;
end Cov_Inv_P;
