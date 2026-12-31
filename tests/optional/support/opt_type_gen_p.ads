package Opt_Type_Gen_P is
   type T is null or range 1 .. 5;
   subtype V is not null T;
   subtype W is not null T range 2 .. 3;
   type E is null or (P, Q);
   subtype VE is not null E;
end Opt_Type_Gen_P;
