--  'Valid_Scalars checks the predicate of a subtype that includes null, also
--  in components, whether assertions are enabled or not (as 'Valid)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pred_Valid is
   subtype O is null or Integer;
   subtype S is O with Dynamic_Predicate => S /= 7;
   subtype V is Integer with Dynamic_Predicate => V /= 7;
   subtype Opt_V is null or V;
   type Arr_O is array (1 .. 3) of O;
   type Arr_I is array (1 .. 3) of Integer;
   type Arr_S is array (1 .. 3) of S;
   type Arr_N is array (1 .. 3) of not null Opt_V;
   type Arr_R is array (1 .. 3) of S range 1 .. 9;
   type Rec_O is record
      F : O;
      G : Integer;
   end record;
   type Rec_S is record
      F : S;
      G : Integer;
   end record;
   type Rec_R is record
      F : S range 1 .. 9;
   end record;

   A1 : Arr_S := (1, null, 3);
   B1 : Arr_O with Import, Address => A1'Address;
   A2 : Arr_N := (1, 2, 3);
   B2 : Arr_I with Import, Address => A2'Address;
   A3 : Arr_R := (1, null, 3);
   B3 : Arr_O with Import, Address => A3'Address;
   A4 : Rec_S := (null, 1);
   B4 : Rec_O with Import, Address => A4'Address;
   A5 : Rec_R := (F => 1);
   B5 : O with Import, Address => A5'Address;
   A6 : S := 1;
   B6 : O with Import, Address => A6'Address;

   procedure Show is
   begin
      Put_Line (A1'Valid_Scalars'Image & A2'Valid_Scalars'Image
                & A3'Valid_Scalars'Image & A4'Valid_Scalars'Image
                & A5'Valid_Scalars'Image & A6'Valid_Scalars'Image);
   end Show;
begin
   Show;
   B1 (2) := 7;
   B2 (2) := 7;
   B3 (2) := 7;
   B4.F := 7;
   B5 := 7;
   B6 := 7;
   Show;
end Opt_Pred_Valid;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: TRUETRUETRUETRUETRUETRUE
--  OUTPUT: FALSEFALSEFALSEFALSEFALSEFALSE
--  TEST: run -gnatX0 -gnatws -gnata -O2
--  OUTPUT: TRUETRUETRUETRUETRUETRUE
--  OUTPUT: FALSEFALSEFALSEFALSEFALSEFALSE
