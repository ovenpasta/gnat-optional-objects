package body Opt_Formal_Dflt_P is
   function Next (I : Integer) return Integer is
   begin
      Calls := Calls + 1;
      return I;
   end Next;

   function F
     (L : null or K;
      M : Integer := Next (5);
      N : Integer := Next (6)) return null or K is
   begin
      return K (Integer (K'(L)) * 100 + M * 10 + N);
   end F;

   procedure P (L : null or K; O : out Integer; M : Integer := Next (4)) is
   begin
      O := Integer (K'(L)) * 100 + M;
   end P;
end Opt_Formal_Dflt_P;
