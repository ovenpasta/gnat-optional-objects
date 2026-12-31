with Ada.Text_IO;
with Ada.Unchecked_Deallocation;
package body Opt_Formal_Ctrl_P is
   type Acc is access all Integer;
   procedure Free is new Ada.Unchecked_Deallocation (Integer, Acc);

   procedure Adjust (X : in out C) is
   begin
      if X.P /= null then
         X.P := Acc'(new Integer'(X.P.all));
         Live := Live + 1;
      end if;
   end Adjust;

   procedure Finalize (X : in out C) is
      A : Acc := Acc (X.P);
   begin
      if A /= null then
         Free (A);
         X.P := null;
         Live := Live - 1;
      end if;
   end Finalize;

   function Make (I : Integer) return R is
   begin
      Live := Live + 1;
      return
        (X => I,
         H => (Ada.Finalization.Controlled with P => Acc'(new Integer'(I))));
   end Make;

   function Value (L : R) return Integer is
   begin
      if L.X /= L.H.P.all then
         Ada.Text_IO.Put_Line ("FAILED value");
      end if;
      return L.X;
   end Value;

   function "+" (L, Q : null or R) return R is
   begin
      return Make (Value (R'(L)) + Value (R'(Q)));
   end "+";

   function "-" (L, Q : R) return null or R is
   begin
      return Make (Value (L) - Value (Q));
   end "-";

   function F (L : null or R) return null or R is
   begin
      return Make (2 * Value (R'(L)));
   end F;
end Opt_Formal_Ctrl_P;
