pragma Suppress (Interference_Check);

package body Opt_Xu_Quiet is
   procedure Put (X : null or Rec) is
   begin
      Store := X;
   end Put;

   function Get return null or Rec is (Store);

   procedure Twice (X : in out null or String) is
   begin
      if X /= null then
         declare
            V : constant String := X;
         begin
            X := V & V;
         end;
      end if;
   end Twice;

   procedure Clear is
   begin
      Store := null;
   end Clear;
end Opt_Xu_Quiet;
