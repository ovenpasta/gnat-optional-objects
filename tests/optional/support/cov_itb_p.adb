with Cov_Pk;
package body Cov_Itb_P is
   function First (B : Bag) return Positive is (1);
   function Next (B : Bag; C : Positive) return Positive is
   begin
      Y := null;
      Cov_Pk.Kill;
      Cov_Pk.Report ("read after kill: " & B.A (1 .. 4));
      return C + 1;
   end Next;
   function Has_Element (B : Bag; C : Positive) return Boolean is (C <= 3);
   function Element (B : Bag; C : Positive) return Character is (B.A (C));
end Cov_Itb_P;
