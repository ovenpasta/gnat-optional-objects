--  Review 8 R4: Pin probed 16 KiB of stack at every call, so that a task
--  with a stack of 24 KiB or less could not take a single pin at shallow
--  depth (Storage_Error). It now probes 3 KiB (enough for itself and for
--  the Unpin of the pin), and 6 KiB only before an allocation.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Opt_Rt_Small_Stack is
   type Arr is array (1 .. 4) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;

   procedure P (A : in out Arr) with No_Inline;
   procedure P (A : in out Arr) is
   begin
      A (1) := A (1) + 1;
   end P;

   task type W (Size : Positive) is
      pragma Storage_Size (Size);
      entry Done (Msg : out String; Last : out Natural);
   end W;

   task body W is
      X   : null or Rec := Rec'(others => <>);
      Res : String (1 .. 60);
      L   : Natural;
   begin
      begin
         for I in 1 .. 100 loop
            P (X.A);
         end loop;

         X := null;
         L := 7;
         Res (1 .. L) := "pins ok";
      exception
         when E : others =>
            declare
               N : constant String := Exception_Name (E);
            begin
               L := N'Length;
               Res (1 .. L) := N;
            end;
      end;

      accept Done (Msg : out String; Last : out Natural) do
         Msg (Msg'First .. Msg'First + L - 1) := Res (1 .. L);
         Last := Msg'First + L - 1;
      end Done;
   end W;

begin
   for K in 2 .. 8 loop
      declare
         T    : W (K * 4096);
         Msg  : String (1 .. 60);
         Last : Natural;
      begin
         T.Done (Msg, Last);
         Put_Line ("size" & Integer'Image (K * 4) & "K: " & Msg (1 .. Last));
      end;
   end loop;
end Opt_Rt_Small_Stack;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: size 8K: pins ok
--  OUTPUT: size 12K: pins ok
--  OUTPUT: size 16K: pins ok
--  OUTPUT: size 20K: pins ok
--  OUTPUT: size 24K: pins ok
--  OUTPUT: size 28K: pins ok
--  OUTPUT: size 32K: pins ok

--  TEST: run -gnatX0 -O2
--  OUTPUT: size 8K: pins ok
--  OUTPUT: size 12K: pins ok
--  OUTPUT: size 16K: pins ok
--  OUTPUT: size 20K: pins ok
--  OUTPUT: size 24K: pins ok
--  OUTPUT: size 28K: pins ok
--  OUTPUT: size 32K: pins ok
