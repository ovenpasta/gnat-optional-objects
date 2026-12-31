separate (Opt_Generic_Stub.Mid.G)
procedure Inner (X : null or N; Y : null or D) is
   T : null or N;
begin
   T := X;
   V := T;
   Put_Line ("G " & Boolean'Image (V = X) & " " & Boolean'Image (Y = null));
end Inner;
