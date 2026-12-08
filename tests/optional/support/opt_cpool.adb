with System.Memory;
package body Opt_CPool is
   procedure Allocate (P : in out Pool; A : out System.Address;
     S : Storage_Count; Al : Storage_Count) is
   begin
      Allocs := Allocs + 1;
      A := System.Memory.Alloc (System.Memory.size_t (S + 16)) + 16;
   end Allocate;
   procedure Deallocate (P : in out Pool; A : System.Address;
     S : Storage_Count; Al : Storage_Count) is
   begin
      Deallocs := Deallocs + 1;
      System.Memory.Free (A - 16);
   end Deallocate;
end Opt_CPool;
