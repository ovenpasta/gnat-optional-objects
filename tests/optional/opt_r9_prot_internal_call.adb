--  Internal call of a protected subprogram with a part of an optional
--  component of the protected object as in out actual (review 8 e11): the
--  message names the protected object, not the internal formal "_Object".

procedure Opt_R9_Prot_Internal_Call is
   type Invoice is record
      Total : Natural := 0;
   end record;
   type Entry_T is record
      Bill : null or Invoice;
   end record;
   type Tab is array (1 .. 3) of Entry_T;
   protected P is
      procedure Adjust (Id : Positive; Discount : Natural);
   private
      Table : Tab;
   end P;
   protected body P is
      procedure Fix (B : in out Invoice; Discount : Natural) is
      begin
         B.Total := B.Total - Natural'Min (Discount, B.Total);
      end Fix;
      procedure Adjust (Id : Positive; Discount : Natural) is
      begin
         if Table (Id).Bill /= null then
            Fix (Table (Id).Bill, Discount);
         end if;
      end Adjust;
   end P;
begin
   P.Adjust (1, 5);
end Opt_R9_Prot_Internal_Call;

--  TEST: error -gnatX0
--  EXPECT: is (part of) the protected object of the call
--  NOT-EXPECT: _Object
