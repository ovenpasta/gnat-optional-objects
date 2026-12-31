package Opt_Formal_Dflt_P is
   Calls : Natural := 0;
   function Next (I : Integer) return Integer;
   --  Return I and count the calls

   type K is range -1000 .. 1000;
   function F
     (L : null or K;
      M : Integer := Next (5);
      N : Integer := Next (6)) return null or K;
   procedure P (L : null or K; O : out Integer; M : Integer := Next (4));
end Opt_Formal_Dflt_P;
