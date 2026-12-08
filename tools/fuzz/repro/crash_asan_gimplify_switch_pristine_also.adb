--  Control: stock GNAT 16.1 also crashes:
--  gcc -Bgcc/pristine/ -c -gnat2022 -fsanitize=address crash_asan_gimplify_switch_pristine_also.adb
--  -> GNAT BUG DETECTED ... gimplify_switch_expr, at gimplify.cc:3097

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Crash_Asan_Gimplify_Switch_Pristine_Also is
   type Ctl is new Ada.Finalization.Controlled with record
      K : Integer := 0;
   end record;
   type R is record
      K : Integer := 0;
      C : Ctl;
   end record;
   G : R;
   function Get (C : R) return Integer is (C.K);
   function Img (I : Integer) return String is (Integer'Image (I));
   procedure Tr (S : String) is begin Put_Line (S); end Tr;
begin
   if G.K = 0 then
      Tr ("v33" & Img ((case (G.K) mod 3 is when 0 => 8, when 1 => (declare C32 : constant R := G; begin Get (C32)), when others => (G.K + 2) mod 1000)));
   end if;
end Crash_Asan_Gimplify_Switch_Pristine_Also;
