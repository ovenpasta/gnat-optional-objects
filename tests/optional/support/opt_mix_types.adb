pragma Suppress (Interference_Check);

package body Opt_Mix_Types is
   procedure Kill is
   begin
      G := null;
   end Kill;

   procedure Clear_K is
   begin
      K := (N => null);
   end Clear_K;

   procedure Use_In_Unchecked (S : in out String) is
   begin
      S (S'First) := 'u';
   end Use_In_Unchecked;
end Opt_Mix_Types;
