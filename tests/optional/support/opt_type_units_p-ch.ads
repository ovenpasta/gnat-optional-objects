package Opt_Type_Units_P.Ch is
   type RR is record F : T := Two; G : N; H : Nest.M := 15; end record;
   subtype L is N range 1 .. 3;
   function F (X : L) return T is (if X = null then null else Three);
private
   PP : Z := 4;
end Opt_Type_Units_P.Ch;
