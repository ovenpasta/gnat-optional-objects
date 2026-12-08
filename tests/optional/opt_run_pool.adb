--  Under pragma Default_Storage_Pool (review2/a5), the access type of an
--  optional wrapper still uses the standard storage pool, for allocation
--  (Adjust) and deallocation (Finalize) alike; user access types declared
--  in the same region use the user pool.

with Ada.Text_IO;      use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with Ada.Unchecked_Deallocation;
with Opt_CPool;
with Opt_Pool_Types;   use Opt_Pool_Types;

procedure Opt_Run_Pool is
   type Peek is record
      P : T_Access;
   end record;
   function To_O is new Ada.Unchecked_Conversion (Peek, O);
   function To_Peek is new Ada.Unchecked_Conversion (O, Peek);
   procedure Free is new Ada.Unchecked_Deallocation (T, T_Access);

   X, Y : O;
   N    : T_Access := new T'(I => 1, S => (others => 'a'));
begin
   X := To_O ((P => N));      --  Adjust allocates a copy (standard pool)
   Free (N);                  --  user pool
   Y := X;
   Y := X;
   Put_Line ("allocs" & Opt_CPool.Allocs'Image
             & " deallocs" & Opt_CPool.Deallocs'Image
             & " data " & To_Peek (Y).P.S);
end Opt_Run_Pool;

--  TEST: run -gnatX0
--  WITH: support/opt_cpool.ads support/opt_cpool.adb support/opt_pool_types.ads
--  VALGRIND
--  OUTPUT: allocs 1 deallocs 1 data aaaaaaaaaa
