--  Fuzzer observation (seeds 3606, 3858; reduced with reduce.py, then by
--  hand). INFORMATIONAL, probably not a bug: a self-assignment through an
--  alias (A0 is G, so A0.Right.Right := G.Right.Right copies an optional
--  onto itself) makes a copy with the check on (one more Adjust/Finalize of
--  the controlled payload) and none with the check suppressed. RM 7.6(19-21)
--  allows both, but it is an observable difference between the two builds
--  of a non-interfering program (the "check on == check suppressed" oracle
--  flags it).
--  Commands: gnatmake -q -f -gnatX0 -g info_self_assign_alias_extra_adjust.adb -o on && ./on
--            gnatmake -q -f -gnatX0 -g -gnatec=sup.adc info_self_assign_alias_extra_adjust.adb -o off && ./off
--            (sup.adc: pragma Suppress (Interference_Check);)
--  Check on:         Adjust 1, Finalize 1
--  Check suppressed: Adjust 0, Finalize 0
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;
procedure Info_Self_Assign_Alias_Extra_Adjust is
   package Pay is
      Adj, Fin : Natural := 0;
      type Ctl is new Ada.Finalization.Controlled with null record;
      overriding procedure Adjust (C : in out Ctl);
      overriding procedure Finalize (C : in out Ctl);
   end Pay;
   package body Pay is
      procedure Adjust (C : in out Ctl) is begin Adj := Adj + 1; end Adjust;
      procedure Finalize (C : in out Ctl) is begin Fin := Fin + 1; end Finalize;
   end Pay;
   type Leaf is record
      K : Integer := 0;
      P : Pay.Ctl;
   end record;
   type Node is record
      L           : null or Leaf;
      Left, Right : null or Node;
   end record;
   G : null or Node;
   procedure P2 (A0 : in out null or Node) is
   begin
      A0.Right.Right := G.Right.Right;
   end P2;
begin
   G := Node'(L => null, Left => null,
              Right => Node'(L => null, Left => null,
                             Right => Node'(L => Leaf'(K => 1, P => <>), others => <>)));
   Pay.Adj := 0; Pay.Fin := 0;
   P2 (G);
   Put_Line ("Adjust" & Pay.Adj'Image & ", Finalize" & Pay.Fin'Image);
end Info_Self_Assign_Alias_Extra_Adjust;
