--  Optional types declared outside of a generic package, in its profiles,
--  objects and components: the spec and the body of the template, the
--  instances and their clients must all denote the same types

--  TEST: run -gnatX0
--  WITH: support/opt_gp_types.ads support/opt_gp_outer.ads support/opt_gp_outer.adb
--  WITH: support/opt_gp_g.ads support/opt_gp_g.adb support/opt_gp_g-child.ads support/opt_gp_g-child.adb
--  WITH: support/opt_gp_wrap.ads support/opt_gp_wrap.adb
--  VALGRIND
--  OUTPUT:  1 n  5
--  OUTPUT:  1 c GREEN
--  OUTPUT:  1 s hello
--  OUTPUT:  1 p  3 4
--  OUTPUT:  2 n  5
--  OUTPUT:  2 c GREEN
--  OUTPUT:  2 s hello
--  OUTPUT:  2 p  3 4
--  OUTPUT:  2 n null
--  OUTPUT:  2 c null
--  OUTPUT:  2 s null
--  OUTPUT:  2 p null
--  OUTPUT:  1 n null
--  OUTPUT:  1 c null
--  OUTPUT:  1 s null
--  OUTPUT:  1 p null
--  OUTPUT:  2 n  8
--  OUTPUT:  2 c RED
--  OUTPUT:  2 s child
--  OUTPUT:  2 p  1 2
--  OUTPUT:  2 const  12 const
--  OUTPUT:  2 old null null null null
--  OUTPUT:  2 const  12 const
--  OUTPUT:  2 old  8 RED child  1 2
--  OUTPUT:  7 n  8
--  OUTPUT:  7 c RED
--  OUTPUT:  7 s child
--  OUTPUT:  7 p  1 2
--  OUTPUT: wrap child
--  OUTPUT:  7 n null
--  OUTPUT:  7 c null
--  OUTPUT:  7 s null
--  OUTPUT:  7 p null
--  OUTPUT: wrap null
--  OUTPUT: plain DARK
--  OUTPUT: plain DARK
--  OUTPUT: plain DARK
--  OUTPUT: plain null
--  OUTPUT: plain DARK
--  OUTPUT: plain null
--  OUTPUT: local  9 ON
--  OUTPUT: local null null
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_gp_types.ads support/opt_gp_outer.ads support/opt_gp_outer.adb
--  WITH: support/opt_gp_g.ads support/opt_gp_g.adb support/opt_gp_g-child.ads support/opt_gp_g-child.adb
--  WITH: support/opt_gp_wrap.ads support/opt_gp_wrap.adb
--  VALGRIND
--  OUTPUT:  1 n  5
--  OUTPUT:  1 c GREEN
--  OUTPUT:  1 s hello
--  OUTPUT:  1 p  3 4
--  OUTPUT:  2 n  5
--  OUTPUT:  2 c GREEN
--  OUTPUT:  2 s hello
--  OUTPUT:  2 p  3 4
--  OUTPUT:  2 n null
--  OUTPUT:  2 c null
--  OUTPUT:  2 s null
--  OUTPUT:  2 p null
--  OUTPUT:  1 n null
--  OUTPUT:  1 c null
--  OUTPUT:  1 s null
--  OUTPUT:  1 p null
--  OUTPUT:  2 n  8
--  OUTPUT:  2 c RED
--  OUTPUT:  2 s child
--  OUTPUT:  2 p  1 2
--  OUTPUT:  2 const  12 const
--  OUTPUT:  2 old null null null null
--  OUTPUT:  2 const  12 const
--  OUTPUT:  2 old  8 RED child  1 2
--  OUTPUT:  7 n  8
--  OUTPUT:  7 c RED
--  OUTPUT:  7 s child
--  OUTPUT:  7 p  1 2
--  OUTPUT: wrap child
--  OUTPUT:  7 n null
--  OUTPUT:  7 c null
--  OUTPUT:  7 s null
--  OUTPUT:  7 p null
--  OUTPUT: wrap null
--  OUTPUT: plain DARK
--  OUTPUT: plain DARK
--  OUTPUT: plain DARK
--  OUTPUT: plain null
--  OUTPUT: plain DARK
--  OUTPUT: plain null
--  OUTPUT: local  9 ON
--  OUTPUT: local null null

with Ada.Text_IO;  use Ada.Text_IO;
with Opt_Gp_Types; use Opt_Gp_Types;
with Opt_Gp_Outer; use Opt_Gp_Outer;
with Opt_Gp_G;
with Opt_Gp_G.Child;
with Opt_Gp_Wrap;

procedure Opt_Generic_Profile is

   package One is new Opt_Gp_G (1);
   package Two is new Opt_Gp_G (2);
   package Kid is new Two.Child;
   package Wrap is new Opt_Gp_Wrap;
   package In_Outer is new Opt_Gp_Outer.Inner;

   --  A generic nested in this unit, with a local type

   type Switch is (Off, On);

   generic
   package Nested is
      procedure Set (N : null or Integer; S : null or Switch := null);
      function N return null or Integer;
      function S return null or Switch;
   end Nested;

   package body Nested is
      Vn : null or Integer;
      Vs : null or Switch;

      procedure Keep (N : null or Integer; S : null or Switch);

      procedure Set (N : null or Integer; S : null or Switch := null) is
      begin
         Keep (N, S);
      end Set;

      procedure Keep (N : null or Integer; S : null or Switch) is
      begin
         Vn := N;
         Vs := S;
      end Keep;

      function N return null or Integer is (Vn);
      function S return null or Switch is (Vs);
   end Nested;

   package Loc is new Nested;

   procedure Show_Local is
      A : constant null or Integer := Loc.N;
      B : constant null or Switch  := Loc.S;
   begin
      Put_Line ("local "
                & (if A = null then "null" else Integer'Image (A)) & " "
                & (if B = null then "null" else Switch'Image (B)));
   end Show_Local;

   procedure Show_Wrap is
      S : constant null or String := Wrap.Last_S;
   begin
      Put_Line ("wrap " & (if S = null then "null" else S));
   end Show_Wrap;

   R : Two.Rec;

begin
   --  Values go into one instance and from there into the other

   One.Put_N (5);
   One.Put_C (Green);
   One.Put_S ("hello");
   One.Put_P (Point'(3, 4));
   Two.Put_N (One.Get_N);
   Two.Put_C (One.Get_C);
   Two.Put_S (One.Get_S);
   Two.Put_P (One.Get_P);

   --  Null defaults, and nulls from one instance to the other

   Two.Put_N;
   Two.Put_C;
   Two.Put_S;
   Two.Put_P;
   One.Put_N (Two.Vn);
   One.Put_C (Two.Vc);
   One.Put_S (Two.Vs);
   One.Put_P (Two.Vp);

   Kid.Forward (8, Red, "child", Point'(1, 2));
   R := (N => One.Get_N, C => One.Get_C, S => One.Get_S, P => One.Get_P);
   Two.Copy_All (R);
   R := Kid.Both;
   Two.Copy_All (R);

   Wrap.Run (R.N, R.C, R.S, R.P);
   Show_Wrap;
   Wrap.Run (One.Get_N, One.Get_C, One.Get_S, One.Get_P);
   Show_Wrap;

   In_Outer.Set (Dark);
   Plain (In_Outer.Get);
   In_Outer.Set (null);
   Plain (In_Outer.Get);

   Loc.Set (9, On);
   Show_Local;
   Loc.Set (null);
   Show_Local;
end Opt_Generic_Profile;
