--  Interference check (pins), item 0: -gnatd_O lists, per unit, the number
--  of dereferences of optional objects in each state of the verifier; this
--  program has one of each kind that the regions decide (pinned, elided
--  because no call may execute user code, an actual passed by copy for the
--  only call, a sequenced operand) and of those judged by the verifier.

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Verify_Stats is
   type Rec is record
      S : String (1 .. 8) := (others => 'a');
      N : Integer := 1;
   end record;
   X : null or Rec := (S => (others => 'a'), N => 1);
   V : Integer := 0;

   procedure Use_S (S : String) is
   begin
      V := V + S'Length;
   end Use_S;

   function Twice (N : Integer) return Integer is (2 * N);
begin
   Use_S (X.S);                       --  pinned
   V := V + X.N;                      --  no call: elided E1
   V := Twice (X.N);                  --  by copy for the only call: E2
   if X.N > 0 and then Twice (V) > 0 then   --  sequenced operand: E5
      Put_Line (V'Image);
   end if;
end Opt_Pin_Verify_Stats;

--  TEST: compile -gnatX0 -gnatd_O
--  EXPECT: optional dereferences of Opt_Pin_Verify_Stats (body):
--  EXPECT-LINE: pinned: 1
--  EXPECT-LINE: elided E2 (by-copy actual): 1
--  EXPECT-LINE: elided E5 (sequenced): 1
--  EXPECT-LINE: rejected: 0
--  NOT-EXPECT: elided E1 (no call): 0

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  2
