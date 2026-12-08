--  Helper for opt_xu_reject.ads: types of every kind declared in another
--  unit than their null inclusions

package Opt_Xu_Kinds is
   type Priv is private;
   type Lim is limited record
      I : Integer;
   end record;
   type Tag is tagged record
      I : Integer;
   end record;
   type Rec is record
      I : Integer;
   end record;
   subtype Sub is Rec;
   type Vec is array (Positive range <>) of Integer;
   subtype Vec3 is Vec (1 .. 3);
   type Gho is record
      I : Integer;
   end record with Ghost;
private
   type Hidden;
   type Hidden_Ptr is access Hidden;
   type Priv is record
      I : Integer;
   end record;
end Opt_Xu_Kinds;
