--  A type derived, in a generic unit, from a formal type derived from T has
--  the subprograms of T with null or T in the instances, for integer and real
--  types: the actual overrides or inherits them, or is T.

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7TRUE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7TRUE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7TRUE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7TRUE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7TRUE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7TRUE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7TRUE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7TRUE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7TRUE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00TRUE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00TRUE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00TRUE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00TRUE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00TRUE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00TRUE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5TRUE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5TRUE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5TRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  VALGRIND
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7TRUE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7TRUE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7TRUE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7TRUE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7TRUE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7TRUE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7TRUE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7TRUE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7TRUE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00TRUE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00TRUE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00TRUE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00TRUE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00TRUE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00TRUE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5TRUE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5TRUE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5TRUE

--  TEST: run -gnatX0 -gnatVa
--  VALGRIND
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7TRUE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7TRUE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7FALSE
--  OUTPUT: PI.S 7TRUE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7TRUE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7TRUE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7FALSE
--  OUTPUT: PG.S 7TRUE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7TRUE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7TRUE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7FALSE
--  OUTPUT: PM.S 7TRUE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00TRUE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00TRUE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00FALSE
--  OUTPUT: PFl.S 1.50000E+00TRUE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00TRUE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00TRUE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00FALSE
--  OUTPUT: PFr.S 1.50000E+00TRUE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5TRUE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5TRUE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5FALSE
--  OUTPUT: PFx.S 1.5TRUE

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Inherit_Formal_4 is
   package PI is
      type T is range 0 .. 100;
      procedure S (Y : T; X : null or T);
      function F (Y : T) return null or T;
   end PI;
   package body PI is
      procedure S (Y : T; X : null or T) is begin Put_Line ("PI.S" & Y'Image
         & Boolean'Image (X = null)); end S;
      function F (Y : T) return null or T is (Y);
   end PI;
   package OI is
      type T is new PI.T;
      procedure S (Y : T; X : null or T);
      type N is new PI.T;
   end OI;
   package body OI is
      procedure S (Y : T; X : null or T) is begin Put_Line ("wrong"); end S;
   end OI;
   generic type Ft is new PI.T; package GI is
      type Dt is new Ft;
      procedure Go;
   end GI;
   package body GI is
      procedure Go is
         X : null or PI.T := PI.T'(7); A : Dt := 7; B : Ft := 7;
      begin S (B, X); S (A, X); X := F (A); S (A, X); S (A, null); end Go;
   end GI;
   package G1I is new GI (OI.T); package G2I is new GI (OI.N);
   package G3I is new GI (PI.T);
   package PG is
      type T is new Integer;
      procedure S (Y : T; X : null or T);
      function F (Y : T) return null or T;
   end PG;
   package body PG is
      procedure S (Y : T; X : null or T) is begin Put_Line ("PG.S" & Y'Image
         & Boolean'Image (X = null)); end S;
      function F (Y : T) return null or T is (Y);
   end PG;
   package OG is
      type T is new PG.T;
      procedure S (Y : T; X : null or T);
      type N is new PG.T;
   end OG;
   package body OG is
      procedure S (Y : T; X : null or T) is begin Put_Line ("wrong"); end S;
   end OG;
   generic type Ft is new PG.T; package GG is
      type Dt is new Ft;
      procedure Go;
   end GG;
   package body GG is
      procedure Go is
         X : null or PG.T := PG.T'(7); A : Dt := 7; B : Ft := 7;
      begin S (B, X); S (A, X); X := F (A); S (A, X); S (A, null); end Go;
   end GG;
   package G1G is new GG (OG.T); package G2G is new GG (OG.N);
   package G3G is new GG (PG.T);
   package PM is
      type T is mod 16;
      procedure S (Y : T; X : null or T);
      function F (Y : T) return null or T;
   end PM;
   package body PM is
      procedure S (Y : T; X : null or T) is begin Put_Line ("PM.S" & Y'Image
         & Boolean'Image (X = null)); end S;
      function F (Y : T) return null or T is (Y);
   end PM;
   package OM is
      type T is new PM.T;
      procedure S (Y : T; X : null or T);
      type N is new PM.T;
   end OM;
   package body OM is
      procedure S (Y : T; X : null or T) is begin Put_Line ("wrong"); end S;
   end OM;
   generic type Ft is new PM.T; package GM is
      type Dt is new Ft;
      procedure Go;
   end GM;
   package body GM is
      procedure Go is
         X : null or PM.T := PM.T'(7); A : Dt := 7; B : Ft := 7;
      begin S (B, X); S (A, X); X := F (A); S (A, X); S (A, null); end Go;
   end GM;
   package G1M is new GM (OM.T); package G2M is new GM (OM.N);
   package G3M is new GM (PM.T);
   package PFl is
      type T is digits 6;
      procedure S (Y : T; X : null or T);
      function F (Y : T) return null or T;
   end PFl;
   package body PFl is
      procedure S (Y : T; X : null or T) is begin Put_Line ("PFl.S" & Y'Image
         & Boolean'Image (X = null)); end S;
      function F (Y : T) return null or T is (Y);
   end PFl;
   package OFl is
      type T is new PFl.T;
      procedure S (Y : T; X : null or T);
      type N is new PFl.T;
   end OFl;
   package body OFl is
      procedure S (Y : T; X : null or T) is begin Put_Line ("wrong"); end S;
   end OFl;
   generic type Ft is new PFl.T; package GFl is
      type Dt is new Ft;
      procedure Go;
   end GFl;
   package body GFl is
      procedure Go is
         X : null or PFl.T := PFl.T'(1.5); A : Dt := 1.5; B : Ft := 1.5;
      begin S (B, X); S (A, X); X := F (A); S (A, X); S (A, null); end Go;
   end GFl;
   package G1Fl is new GFl (OFl.T); package G2Fl is new GFl (OFl.N);
   package G3Fl is new GFl (PFl.T);
   package PFr is
      type T is digits 6 range 0.0 .. 9.0;
      procedure S (Y : T; X : null or T);
      function F (Y : T) return null or T;
   end PFr;
   package body PFr is
      procedure S (Y : T; X : null or T) is begin Put_Line ("PFr.S" & Y'Image
         & Boolean'Image (X = null)); end S;
      function F (Y : T) return null or T is (Y);
   end PFr;
   package OFr is
      type T is new PFr.T;
      procedure S (Y : T; X : null or T);
      type N is new PFr.T;
   end OFr;
   package body OFr is
      procedure S (Y : T; X : null or T) is begin Put_Line ("wrong"); end S;
   end OFr;
   generic type Ft is new PFr.T; package GFr is
      type Dt is new Ft;
      procedure Go;
   end GFr;
   package body GFr is
      procedure Go is
         X : null or PFr.T := PFr.T'(1.5); A : Dt := 1.5; B : Ft := 1.5;
      begin S (B, X); S (A, X); X := F (A); S (A, X); S (A, null); end Go;
   end GFr;
   package G1Fr is new GFr (OFr.T); package G2Fr is new GFr (OFr.N);
   package G3Fr is new GFr (PFr.T);
   package PFx is
      type T is delta 0.25 range 0.0 .. 10.0;
      procedure S (Y : T; X : null or T);
      function F (Y : T) return null or T;
   end PFx;
   package body PFx is
      procedure S (Y : T; X : null or T) is begin Put_Line ("PFx.S" & Y'Image
         & Boolean'Image (X = null)); end S;
      function F (Y : T) return null or T is (Y);
   end PFx;
   package OFx is
      type T is new PFx.T;
      procedure S (Y : T; X : null or T);
      type N is new PFx.T;
   end OFx;
   package body OFx is
      procedure S (Y : T; X : null or T) is begin Put_Line ("wrong"); end S;
   end OFx;
   generic type Ft is new PFx.T; package GFx is
      type Dt is new Ft;
      procedure Go;
   end GFx;
   package body GFx is
      procedure Go is
         X : null or PFx.T := PFx.T'(1.5); A : Dt := 1.5; B : Ft := 1.5;
      begin S (B, X); S (A, X); X := F (A); S (A, X); S (A, null); end Go;
   end GFx;
   package G1Fx is new GFx (OFx.T); package G2Fx is new GFx (OFx.N);
   package G3Fx is new GFx (PFx.T);
begin
   G1I.Go; G2I.Go; G3I.Go;
   G1G.Go; G2G.Go; G3G.Go;
   G1M.Go; G2M.Go; G3M.Go;
   G1Fl.Go; G2Fl.Go; G3Fl.Go;
   G1Fr.Go; G2Fr.Go; G3Fr.Go;
   G1Fx.Go; G2Fx.Go; G3Fx.Go;
end Opt_Inherit_Formal_4;
