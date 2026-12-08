package body Opt_Fail_Malloc is
   function Real_Malloc (N : Interfaces.C.size_t) return System.Address
     with Import, Convention => C, External_Name => "__real_malloc";

   function Wrap_Malloc (N : Interfaces.C.size_t) return System.Address is
      use type Interfaces.C.size_t;
   begin
      if Fail_Size /= 0 and then N = Fail_Size then
         Fail_Size := 0;
         Fail_Hits := Fail_Hits + 1;
         return System.Null_Address;
      end if;

      return Real_Malloc (N);
   end Wrap_Malloc;
end Opt_Fail_Malloc;
