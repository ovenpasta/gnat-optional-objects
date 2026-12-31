package Opt_Type_Units_P is
   type T is null or (One, Two, Three);
   type N is null or range 1 .. 10;
   V : N := 5;
   procedure Q (X : in out N);
   package Nest is
      type M is null or mod 16;
      W : M := 3;
   end Nest;
private
   type Z is null or range 1 .. 9;
   VZ : Z := 9;
end Opt_Type_Units_P;
