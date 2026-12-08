--  Run time of the interference check (review7 B1): the stack probe of Pin
--  must never write beyond the guard page of the stack of a task. A task
--  calls Pin with about R bytes of stack left, for several values of R;
--  the 64 KiB just below its guard page are canary pages mapped by the
--  test (or, if something else is mapped there, a snapshot of it is taken)
--  and must not change. Pin raises Storage_Error when the stack is too
--  short for its probe (3 KiB since review 8, 16 KiB before), and no pin
--  is left behind.

with Ada.Text_IO;             use Ada.Text_IO;
with Interfaces.C;            use Interfaces.C;
with System;                  use System;
with System.Storage_Elements; use System.Storage_Elements;
with System.Optional_Pins;

procedure Opt_Rt_Probe_Guard is

   --  pthread and Linux interfaces

   type Attr_Type is array (1 .. 16) of Interfaces.C.long;
   --  pthread_attr_t (56 bytes on x86-64 GNU/Linux)

   function pthread_self return Address
     with Import, Convention => C, External_Name => "pthread_self";
   function pthread_getattr_np (T : Address; A : access Attr_Type) return int
     with Import, Convention => C, External_Name => "pthread_getattr_np";
   function pthread_attr_getstack
     (A : access Attr_Type; Addr : access Address; Size : access size_t)
      return int
     with Import, Convention => C, External_Name => "pthread_attr_getstack";
   function pthread_attr_getguardsize
     (A : access Attr_Type; Size : access size_t) return int
     with Import, Convention => C,
          External_Name => "pthread_attr_getguardsize";
   function pthread_attr_destroy (A : access Attr_Type) return int
     with Import, Convention => C, External_Name => "pthread_attr_destroy";

   function mmap
     (Addr : Address; Len : size_t; Prot, Flags, Fd : int; Off : long)
      return Address
     with Import, Convention => C, External_Name => "mmap";
   function munmap (Addr : Address; Len : size_t) return int
     with Import, Convention => C, External_Name => "munmap";

   type Iovec is record
      Base : Address;
      Len  : size_t;
   end record
     with Convention => C;

   function getpid return int
     with Import, Convention => C, External_Name => "getpid";
   function process_vm_readv
     (Pid : int; Local : access Iovec; NL : unsigned_long;
      Remote : access Iovec; NR : unsigned_long; Flags : unsigned_long)
      return long
     with Import, Convention => C, External_Name => "process_vm_readv";

   PROT_RW              : constant := 3;
   MAP_PRIVATE_ANON     : constant := 16#22#;
   MAP_FIXED_NOREPLACE  : constant := 16#10_0000#;

   Canary_Size : constant := 64 * 1024;
   type Bytes is array (1 .. Canary_Size) of Interfaces.C.unsigned_char
     with Convention => C;

   Pattern : constant Interfaces.C.unsigned_char := 16#C3#;

   Low      : Integer_Address;   --  lowest address of the stack
   Canary   : Integer_Address;   --  lowest address of the 64 KiB checked
   Mapped   : Boolean := False;  --  canary pages mapped by the test
   Readable : Boolean := False;  --  otherwise, the snapshot was readable
   Before   : access Bytes;

   function Snap (Buf : access Bytes) return Boolean is
      L : aliased Iovec := (Buf.all'Address, Canary_Size);
      R : aliased Iovec := (To_Address (Canary), Canary_Size);
   begin
      return process_vm_readv (getpid, L'Access, 1, R'Access, 1, 0)
        = Canary_Size;
   end Snap;

   function Changed return Natural is
      After : constant access Bytes := new Bytes;
      N     : Natural := 0;
   begin
      if Mapped then
         declare
            C : Bytes with Import, Address => To_Address (Canary);
         begin
            for B of C loop
               if B /= Pattern then
                  N := N + 1;
               end if;
            end loop;
         end;

      elsif Readable and then Snap (After) then
         for J in Bytes'Range loop
            if After (J) /= Before (J) then
               N := N + 1;
            end if;
         end loop;
      end if;

      return N;
   end Changed;

   --  The test

   Blk : aliased Integer := 0;

   procedure Try (R : Integer_Address) is
      Here : aliased Integer := 0;

      procedure Descend is
         Pad : array (1 .. 512) of Character;
         pragma Volatile (Pad);
      begin
         Pad (Pad'Last) := 'x';
         Pad (1) := 'x';

         if To_Integer (Pad'Address) - Low > R + 1024 then
            Descend;
         else
            declare
               Result : String (1 .. 13) := "no exception ";
               Ignore : Boolean;
            begin
               begin
                  System.Optional_Pins.Pin (Blk'Address);
                  Ignore := System.Optional_Pins.Unpin (Blk'Address);
               exception
                  when Storage_Error =>
                     Result := "Storage_Error";
               end;

               Put_Line
                 ("R =" & R'Image & ": " & Result
                  & ", pin count" & System.Optional_Pins.Pin_Count'Image
                  & ", changed below the guard:" & Changed'Image);
            end;
         end if;

         Pad (Pad'Last) := 'y';
      end Descend;

   begin
      if To_Integer (Here'Address) - Low > R then
         Descend;
      end if;
   end Try;

   procedure Run is
      A     : aliased Attr_Type;
      Addr  : aliased Address;
      Size  : aliased size_t;
      Guard : aliased size_t;
      M     : Address;
   begin
      if pthread_getattr_np (pthread_self, A'Access) /= 0
        or else pthread_attr_getstack (A'Access, Addr'Access, Size'Access)
                  /= 0
        or else pthread_attr_getguardsize (A'Access, Guard'Access) /= 0
        or else pthread_attr_destroy (A'Access) /= 0
      then
         Put_Line ("cannot get the stack of the task");
         return;
      end if;

      Low    := To_Integer (Addr);
      Canary := Low - Integer_Address (Guard) - Canary_Size;

      --  Canary pages just below the guard, if nothing is mapped there,
      --  otherwise a snapshot of what is mapped there

      M := mmap (To_Address (Canary), Canary_Size, PROT_RW,
                 MAP_PRIVATE_ANON + MAP_FIXED_NOREPLACE, -1, 0);

      if M = To_Address (Canary) then
         Mapped := True;

         declare
            C : Bytes with Import, Address => M;
         begin
            C := (others => Pattern);
         end;

      else
         if To_Integer (M) /= -1 then
            Ignore_Result : declare
               Ignore : constant int := munmap (M, Canary_Size);
            begin
               null;
            end Ignore_Result;
         end if;

         Before   := new Bytes;
         Readable := Snap (Before);
      end if;

      Try (40_000);
      Try (24_000);
      Try (14_000);
      Try (9_000);
      Try (6_000);
      Try (4_500);
      Try (3_500);
      Try (2_500);

      if Mapped and then munmap (To_Address (Canary), Canary_Size) /= 0 then
         Put_Line ("munmap failed");
      end if;
   end Run;

   task T is
      pragma Storage_Size (512 * 1024);
   end T;

   task body T is
   begin
      Run;
   end T;

begin
   null;
end Opt_Rt_Probe_Guard;

--  TEST: run -gnatX0
--  MEMCHECK: valgrind stack budget measured to the byte; ASan frames are larger (matters with --asan-all only)
--  OUTPUT: R = 40000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 24000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 14000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 9000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 6000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 4500: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 3500: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 2500: Storage_Error, pin count 0, changed below the guard: 0

--  TEST: run -gnatX0 -O2
--  OUTPUT: R = 40000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 24000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 14000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 9000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 6000: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 4500: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 3500: no exception , pin count 0, changed below the guard: 0
--  OUTPUT: R = 2500: Storage_Error, pin count 0, changed below the guard: 0
