package body Opt_Pin_Dup_P is
   procedure Release is
   begin
      X := null;
      declare
         Junk : null or Node;
      begin
         Junk := (Span => (5, 6), Cnt => <>, S => 9, E => 8, F => 7, Next => null);
      end;
   end Release;
   function Valid (C : Counter) return Boolean is (C.N < 1000);
   procedure Bump (C : in out Counter) is
   begin
      Release;
      C.N := C.N + 1;
   end Bump;
   procedure Widen (I : in out Interval) is
   begin
      Release;
      I.Hi := I.Hi + 1;
   end Widen;
   procedure Set (V : out Small) is
   begin
      Release;
      V := 3;
   end Set;
   procedure Twice (V : in out Even) is
   begin
      Release;
      V := V * 2;
   end Twice;
   procedure Inc (V : in out Integer) is
   begin
      Release;
      V := V + 1;
   end Inc;
   procedure Inc_Cases (V : in out Integer) is
   begin
      Release;
      V := V + 1;
   end Inc_Cases;
end Opt_Pin_Dup_P;
