--  Step 3.2 (owner types): assignment of an enclosing record or array that
--  has optional subcomponents, whose source lies in storage owned by the
--  target. The standard protocol for controlled types finalizes the target
--  (which releases the source) before copying the source, so the source is
--  copied first (Optional_Objects.Expand_Owned_Source_Assignment). Each
--  payload must be finalized exactly once, nothing may leak, and valgrind
--  must report no invalid access.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;

procedure Opt_Nat_Gap_Owner is
   type Node is record
      V    : Integer;
      P    : Opt_Ctl.C;
      Next : null or Node;
   end record;

   function Mk (A, B, C : Integer) return Node is
     (V => A, P => <>,
      Next => (V => B, P => <>, Next => (V => C, P => <>, Next => null)));

   function Image (N : Node) return String is
     (N.V'Image & (if N.Next = null then "" else Image (N.Next)));

   procedure Check (Msg : String; N : Node; Expected : String; Live : Integer)
   is
   begin
      if Image (N) = Expected and then Opt_Ctl.Live = Live
        and then Opt_Ctl.Errors = 0
      then
         Put_Line ("ok   " & Msg);
      else
         Put_Line ("FAIL " & Msg & ":" & Image (N) & " live"
                   & Opt_Ctl.Live'Image & " errors" & Opt_Ctl.Errors'Image);
      end if;
   end Check;

   --  Through a formal of mode in out (passed by reference)

   procedure Advance (N : in out Node) is
   begin
      N := N.Next;
   end Advance;

   --  Through a formal of mode in, the source being a part of the target
   --  reached through a global: the source is copied first

   G : Node := Mk (7, 8, 9);

   procedure Set_G (Src : Node) is
   begin
      G := Src;
   end Set_G;

   N : Node := Mk (1, 2, 3);
   M : Node := Mk (4, 5, 6);
begin
   N := N.Next;
   Check ("N := N.Next", N, " 2 3", 8);
   N := Mk (1, 2, 3);
   N := N.Next.Next;
   Check ("N := N.Next.Next", N, " 3", 7);
   N := Mk (1, 2, 3);
   N := Node'(N.Next);
   Check ("qualified source", N, " 2 3", 8);
   N := Mk (1, 2, 3);
   Advance (N);
   Check ("in out formal", N, " 2 3", 8);
   --  Interference check: Set_G replaces G while its formal designates a
   --  part of the value of G (the call pins it), Program_Error is raised
   --  before G is changed. The test runs with the check suppressed too, the
   --  source is then copied first (erroneous use: the formal designates a
   --  value that the assignment releases, but it is not read afterwards).

   begin
      Set_G (G.Next);
      Check ("formal designating a part of the target", G, " 8 9", 7);
   exception
      when Program_Error =>
         Check ("formal designating a part of the target, in use", G,
                " 7 8 9", 8);
         G := G.Next;
   end;
   M := N.Next;
   Check ("distinct objects", M, " 3", 5);
   N := N;
   Check ("self assignment", N, " 2 3", 5);
   N.Next := N.Next.Next;
   Check ("optional component", N, " 2", 4);
end Opt_Nat_Gap_Owner;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: ok   N := N.Next
--  OUTPUT: ok   N := N.Next.Next
--  OUTPUT: ok   qualified source
--  OUTPUT: ok   in out formal
--  OUTPUT: ok   formal designating a part of the target, in use
--  OUTPUT: ok   distinct objects
--  OUTPUT: ok   self assignment
--  OUTPUT: ok   optional component

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: ok   N := N.Next
--  OUTPUT: ok   N := N.Next.Next
--  OUTPUT: ok   qualified source
--  OUTPUT: ok   in out formal
--  OUTPUT: ok   formal designating a part of the target, in use
--  OUTPUT: ok   distinct objects
--  OUTPUT: ok   self assignment
--  OUTPUT: ok   optional component

--  TEST: run -gnatX0 -gnata -gnatVa
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: ok   N := N.Next
--  OUTPUT: ok   N := N.Next.Next
--  OUTPUT: ok   qualified source
--  OUTPUT: ok   in out formal
--  OUTPUT: ok   formal designating a part of the target, in use
--  OUTPUT: ok   distinct objects
--  OUTPUT: ok   self assignment
--  OUTPUT: ok   optional component

--  The source is captured only when it may lie in storage owned by the
--  target: not for two distinct stand-alone objects (with the interference
--  check suppressed, which otherwise rewrites the dereference to pin it)

--  TEST: compile -gnatX0 -gnatG -gnatp
--  WITH: support/opt_ctl.ads
--  EXPECT: m := n.next._p.all;
--  EXPECT: g := S
