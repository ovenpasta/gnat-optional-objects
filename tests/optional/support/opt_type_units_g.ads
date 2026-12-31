generic
   Lim : Integer := 3;
package Opt_Type_Units_G is
   type Score is null or range 0 .. 100;
   type Tone is null or (Do_T, Re_T, Mi_T);
   subtype Pos is not null Score;
   subtype Small is Score range 0 .. 9;
   S : Score := 7;
   T : Tone := Mi_T;
   U : null or Pos;
   type R is record A : null or Pos := 4; B : Tone; end record;
   procedure Bump (X : in out Score);
   function Is_Mi (X : Tone) return Boolean is (X = Mi_T);
   function Get (X : null or Pos) return Score is (X);
private
   type Priv is null or mod 8;
   P : Priv := 1;
end Opt_Type_Units_G;
