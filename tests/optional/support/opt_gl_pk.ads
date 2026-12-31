package Opt_Gl_Pk is
   type Num is new Integer range 0 .. 50;
   type Point is record
      X, Y : Integer;
   end record;
   type Shape is tagged record
      Sides : Integer;
   end record;
end Opt_Gl_Pk;
