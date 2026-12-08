--  Review7 A7: the family of an entry of a protected type with a bound that
--  dereferences an optional object is rejected (it crashed the compiler).

procedure Opt_Unsupported_Prot_Family is
   type Rec is record
      N : Integer := 3;
   end record;
   X : null or Rec := (N => 3);

   protected PF is
      entry E (1 .. X.N);
   end PF;

   protected body PF is
      entry E (for I in 1 .. X.N) when True is
      begin
         null;
      end E;
   end PF;
begin
   null;
end Opt_Unsupported_Prot_Family;

--  TEST: error -gnatX0
--  EXPECT: optional object in the family of an entry of a protected type is not yet supported
