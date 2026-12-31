separate (Opt_Generic_Stub.Mid)
package body G is
   procedure Inner (X : null or N; Y : null or D) is separate;
   procedure Go is
   begin
      Inner (N'(I => 5), null);
   end Go;
end G;
