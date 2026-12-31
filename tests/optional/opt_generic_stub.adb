--  Optional types declared outside of a generic unit whose body is a stub,
--  or is within the subunit of its parent, or has a subunit itself: the
--  wrapper is declared outside of the template in all cases, and is usable
--  after it (in Main, where its equality is directly visible)

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_generic_stub-p.adb support/opt_generic_stub-f.adb support/opt_generic_stub-mid.adb support/opt_generic_stub-mid-g.adb support/opt_generic_stub-mid-g-inner.adb support/opt_generic_stub-u.adb
--  VALGRIND
--  OUTPUT: P TRUE TRUE
--  OUTPUT: F TRUE
--  OUTPUT: G TRUE TRUE
--  OUTPUT: after TRUE TRUE TRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_generic_stub-p.adb support/opt_generic_stub-f.adb support/opt_generic_stub-mid.adb support/opt_generic_stub-mid-g.adb support/opt_generic_stub-mid-g-inner.adb support/opt_generic_stub-u.adb
--  VALGRIND
--  OUTPUT: P TRUE TRUE
--  OUTPUT: F TRUE
--  OUTPUT: G TRUE TRUE
--  OUTPUT: after TRUE TRUE TRUE

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Generic_Stub is
   type L is record Z : Integer := 2; end record;
   type M is record S : String (1 .. 3) := "abc"; end record;
   type N is record I : Integer := 0; end record;
   type C is (Red, Green);
   type D is new Integer;

   --  The first null inclusions of L, M, C and D are in the subunits

   generic
   package P is
      procedure Go;
   end P;
   package body P is separate;

   generic
   function F return Boolean;
   function F return Boolean is separate;

   package Mid is
      generic
      package G is
         V : null or N;
         procedure Go;
      end G;
   end Mid;
   package body Mid is separate;

   --  A generic unit without an instance

   generic
   package U is end U;
   package body U is separate;

   VL : null or L;
   VM : null or M;
   VN : null or N;
   VC : null or C;

   package IP is new P;
   function I_F is new F;
   package IG is new Mid.G;
begin
   IP.Go;
   Put_Line ("F " & Boolean'Image (I_F));
   IG.Go;
   VL := L'(Z => 3);
   VC := Green;
   VN := IG.V;
   Put_Line ("after " & Boolean'Image (VL = L'(Z => 3) and then VM = null)
             & " " & Boolean'Image (VC = Green)
             & " " & Boolean'Image (VN = IG.V and then VN = N'(I => 5)));
end Opt_Generic_Stub;
