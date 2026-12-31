package Opt_Type_Attr_P is
   type I is null or range 1 .. 100;
   type M is null or mod 16;
   type E is null or (Red, Green, Blue, 'x');
   type F is null or digits 6 range -10.0 .. 10.0;
   type X is null or delta 0.25 range -8.0 .. 8.0;
   type D is null or delta 0.01 digits 8;
   subtype I3 is I range 5 .. 7;
   subtype E2 is E range Green .. Blue;
   subtype NI is not null I;
   type Plain is range 1 .. 9;
   subtype OP is null or Plain;
   subtype OP3 is null or Plain range 3 .. 6;
   subtype OInt is null or Integer;
   function Next (N : I) return I renames I'Succ;
   function Img (N : I) return String renames I'Image;
   function Val (S : String) return I renames I'Value;
end Opt_Type_Attr_P;
