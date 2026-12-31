--  The wrapper of "null or T" is declared next to T, wherever the first null
--  inclusion of T is analyzed: in a nested package, in a child or another
--  unit used by the body of the unit of T, in its body whereas an instance in
--  its spec needs it, in the generic child of a generic parent, or in a
--  generic unit nested in the template of T

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_wp_gen.ads support/opt_wp_gen.adb support/opt_wp_a.ads support/opt_wp_a.adb
--  WITH: support/opt_wp_a-util.ads support/opt_wp_a-util.adb support/opt_wp_b.ads support/opt_wp_b.adb
--  WITH: support/opt_wp_b-kid.ads support/opt_wp_b-kid.adb support/opt_wp_r.ads support/opt_wp_r.adb
--  WITH: support/opt_wp_c.ads support/opt_wp_c.adb support/opt_wp_par.ads support/opt_wp_par-kid.ads
--  WITH: support/opt_wp_par-kid.adb
--  VALGRIND
--  OUTPUT: nested TRUE TRUE TRUE
--  OUTPUT: child TRUE
--  OUTPUT: depends TRUE TRUE
--  OUTPUT: instance TRUE TRUE TRUE
--  OUTPUT: parent TRUE TRUE TRUE
--  OUTPUT: inner TRUE TRUE
--  OUTPUT: outer TRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_wp_gen.ads support/opt_wp_gen.adb support/opt_wp_a.ads support/opt_wp_a.adb
--  WITH: support/opt_wp_a-util.ads support/opt_wp_a-util.adb support/opt_wp_b.ads support/opt_wp_b.adb
--  WITH: support/opt_wp_b-kid.ads support/opt_wp_b-kid.adb support/opt_wp_r.ads support/opt_wp_r.adb
--  WITH: support/opt_wp_c.ads support/opt_wp_c.adb support/opt_wp_par.ads support/opt_wp_par-kid.ads
--  WITH: support/opt_wp_par-kid.adb
--  VALGRIND
--  OUTPUT: nested TRUE TRUE TRUE
--  OUTPUT: child TRUE
--  OUTPUT: depends TRUE TRUE
--  OUTPUT: instance TRUE TRUE TRUE
--  OUTPUT: parent TRUE TRUE TRUE
--  OUTPUT: inner TRUE TRUE
--  OUTPUT: outer TRUE

--  TEST: run -gnatX0 -O1 -gnatN
--  WITH: support/opt_wp_gen.ads support/opt_wp_gen.adb support/opt_wp_a.ads support/opt_wp_a.adb
--  WITH: support/opt_wp_a-util.ads support/opt_wp_a-util.adb support/opt_wp_b.ads support/opt_wp_b.adb
--  WITH: support/opt_wp_b-kid.ads support/opt_wp_b-kid.adb support/opt_wp_r.ads support/opt_wp_r.adb
--  WITH: support/opt_wp_c.ads support/opt_wp_c.adb support/opt_wp_par.ads support/opt_wp_par-kid.ads
--  WITH: support/opt_wp_par-kid.adb
--  VALGRIND
--  OUTPUT: nested TRUE TRUE TRUE
--  OUTPUT: child TRUE
--  OUTPUT: depends TRUE TRUE
--  OUTPUT: instance TRUE TRUE TRUE
--  OUTPUT: parent TRUE TRUE TRUE
--  OUTPUT: inner TRUE TRUE
--  OUTPUT: outer TRUE

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Wp_A;
with Opt_Wp_B;
with Opt_Wp_C;
with Opt_Wp_R;
with Opt_Wp_Par.Kid;

procedure Opt_Wrapper_Place is
   type T is record A : Integer := 1; end record;
   type C is (X, Y);

   type Holder is record H : Integer; end record;

   package Nested is
      V : null or T;
      W : null or C;
   end Nested;

   OV : null or T;
   OW : null or C;

   --  A generic unit nested in another one, with an instance in the latter
   --  and one outside, which uses types of the enclosing template

   generic
      type F is private;
      Z : F;
   package Outer is
      package Types is
         type D is record G : F; end record;
         type E is (Lo, Hi);
      end Types;
      use Types;
      generic
      package Inner is
         V : null or F;
         procedure Set (A : null or F; B : null or D; X : null or E);
         function Check return Boolean;
      end Inner;
      function Run return Boolean;
   end Outer;

   package body Outer is
      package body Inner is
         W : null or D;
         K : null or E;
         procedure Set (A : null or F; B : null or D; X : null or E) is
         begin
            V := A;
            W := B;
            K := X;
         end Set;
         function Check return Boolean is
           (V = Z and then W = D'(G => Z) and then K = Hi);
      end Inner;
      function Run return Boolean is
         package I is new Inner;
      begin
         I.Set (Z, D'(G => Z), Hi);
         return I.Check and then I.V /= null;
      end Run;
   end Outer;

   package O1 is new Outer (T, (A => 7));
   package O2 is new Outer (Holder, (H => 8));
   package N1 is new O1.Inner;

   package RI is new Opt_Wp_R.G;
   package CI is new Opt_Wp_C.G;

   package P2 is new Opt_Wp_Par (T);
   package K2 is new P2.Kid;
   use P2;
   PT : null or P2.T;
begin
   Put ("nested " & Boolean'Image (OV = null and then OW = Nested.W));
   Nested.V := T'(A => 2);
   Nested.W := Y;
   Put (" " & Boolean'Image (OV /= Nested.V));
   Put_Line (" " & Boolean'Image (Nested.W = Y and then OW /= Nested.W));

   Put_Line ("child " & Boolean'Image (Opt_Wp_A.Go));
   Put_Line ("depends " & Boolean'Image (Opt_Wp_B.Go) & " "
             & Boolean'Image (RI.Check));
   Put_Line ("instance " & Boolean'Image (Opt_Wp_C.I.Check) & " "
             & Boolean'Image (CI.Two) & " " & Boolean'Image (Opt_Wp_C.Three));

   K2.Set (P2.T'(1, (A => 5)), P2.Green, T'(A => 6));
   PT := K2.Get;
   Put_Line ("parent " & Boolean'Image (PT = P2.T'(1, (A => 5)))
             & " " & Boolean'Image (K2.Get_C = P2.Green)
             & " " & Boolean'Image (K2.Get_E = T'(A => 6)));

   Put_Line ("inner " & Boolean'Image (O1.Run) & " " & Boolean'Image (O2.Run));
   N1.Set (T'(A => 7), O1.Types.D'(G => (A => 7)), O1.Types.Hi);
   Put_Line ("outer " & Boolean'Image (N1.Check));
end Opt_Wrapper_Place;
