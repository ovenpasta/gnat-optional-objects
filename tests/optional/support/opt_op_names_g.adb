package body Opt_Op_Names_G is
   package In_Body is new Inner;

   function Sum (A, B : T) return T is
   begin
      return A + B;
   end Sum;

   function Less (A, B : T) return Boolean is (A < B);
   function Nested_Sum (A, B : T) return T is (In_Body.Sum (A, B));
end Opt_Op_Names_G;
