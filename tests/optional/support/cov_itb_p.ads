package Cov_Itb_P is
   type Bag is record
      A : String (1 .. 64) := (others => 'a');
   end record
     with Iterable => (First => First, Next => Next, Has_Element => Has_Element,
                       Element => Element);
   function First (B : Bag) return Positive;
   function Next (B : Bag; C : Positive) return Positive;
   function Has_Element (B : Bag; C : Positive) return Boolean;
   function Element (B : Bag; C : Positive) return Character;
   type HB is record
      B : Bag;
   end record;
   Y : null or HB;
end Cov_Itb_P;
