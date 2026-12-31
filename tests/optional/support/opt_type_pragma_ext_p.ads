package Opt_Type_Pragma_Ext_P is
   type C is null or range 1 .. 5;
   type My_Conv is null or range 1 .. 5;
   pragma Convention_Identifier (My_Conv, C);
   pragma Convention_Identifier (Name => Conv2, Convention => C);

   procedure Pa (X : Integer);
   pragma External (C, Pa, "opt_type_pa");
   procedure Pb (X : Integer);
   pragma External (Conv2, Entity => Pb, External_Name => "opt_type_pb");

   procedure Qa (X : Integer);
   pragma Import (C, Qa, "opt_type_pa");
   procedure Qb (X : Integer);
   pragma Import (My_Conv, Qb, "opt_type_pb");

   V : C := 3;
   W : My_Conv;
end Opt_Type_Pragma_Ext_P;
