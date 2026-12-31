--  Inherited subprograms with null or D for composite parent types: a record
--  with a controlled part, an array and two private types; predicate of the
--  derived type, access parameter, defaults.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_inherit_h.ads support/opt_inherit_h.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec null
--  OUTPUT: rec 3, heap 3
--  OUTPUT: rec 4, heap 8
--  OUTPUT: rec 1, heap 1
--  OUTPUT: rec 6, heap 1
--  OUTPUT: rec 20, heap 20
--  OUTPUT: rec 12, heap 8
--  OUTPUT: rec null
--  OUTPUT: rec 2, heap 2
--  OUTPUT: rec 20, heap 20
--  OUTPUT: rec null
--  OUTPUT: rec 33, heap 33
--  OUTPUT: rec 34, heap 34
--  OUTPUT: rec 35, heap 35
--  OUTPUT: rec 35, heap 35
--  OUTPUT: def 34, heap 33 5, heap 5 7, heap 7
--  OUTPUT: def 34, heap 33 null 7, heap 7
--  OUTPUT: def null 34, heap 33 3, heap 3
--  OUTPUT: rec 54, heap 54
--  OUTPUT: rec 108, heap 108
--  OUTPUT: rec 2, heap 1
--  OUTPUT: rec null
--  OUTPUT: rec 1, heap 1
--  OUTPUT: rec 11, heap 11
--  OUTPUT: def 11, heap 11 5, heap 5 7, heap 7
--  OUTPUT: set AE 180
--  OUTPUT: get AE 9
--  OUTPUT: inc okrec 10, heap 9
--  OUTPUT: getnest AE 10
--  OUTPUT: rec 11, heap 9
--  OUTPUT: rec 12, heap 9
--  OUTPUT: bump okrec 12, heap 9
--  OUTPUT: decl AE 12
--  OUTPUT: rec 18, heap 18
--  OUTPUT: decl okrec 12, heap 9
--  OUTPUT: func okrec 12, heap 9
--  OUTPUT: arr null
--  OUTPUT: arr 7 7 7 7 7
--  OUTPUT: arr 4 4 4
--  OUTPUT: arr 9 4 4
--  OUTPUT: arr 9 9
--  OUTPUT: arr null
--  OUTPUT: arr 5 5 5 5
--  OUTPUT: priv null
--  OUTPUT: priv 7
--  OUTPUT: priv 8
--  OUTPUT: priv null
--  OUTPUT: priv2 null
--  OUTPUT: priv2 a string that is long enough 7
--  OUTPUT: priv2 a string that is long enough 8
--  OUTPUT: priv2 null

--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  WITH: support/opt_inherit_h.ads support/opt_inherit_h.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec null
--  OUTPUT: rec 3, heap 3
--  OUTPUT: rec 4, heap 8
--  OUTPUT: rec 1, heap 1
--  OUTPUT: rec 6, heap 1
--  OUTPUT: rec 20, heap 20
--  OUTPUT: rec 12, heap 8
--  OUTPUT: rec null
--  OUTPUT: rec 2, heap 2
--  OUTPUT: rec 20, heap 20
--  OUTPUT: rec null
--  OUTPUT: rec 33, heap 33
--  OUTPUT: rec 34, heap 34
--  OUTPUT: rec 35, heap 35
--  OUTPUT: rec 35, heap 35
--  OUTPUT: def 34, heap 33 5, heap 5 7, heap 7
--  OUTPUT: def 34, heap 33 null 7, heap 7
--  OUTPUT: def null 34, heap 33 3, heap 3
--  OUTPUT: rec 54, heap 54
--  OUTPUT: rec 108, heap 108
--  OUTPUT: rec 2, heap 1
--  OUTPUT: rec null
--  OUTPUT: rec 1, heap 1
--  OUTPUT: rec 11, heap 11
--  OUTPUT: def 11, heap 11 5, heap 5 7, heap 7
--  OUTPUT: set AE 180
--  OUTPUT: get AE 9
--  OUTPUT: inc okrec 10, heap 9
--  OUTPUT: getnest AE 10
--  OUTPUT: rec 11, heap 9
--  OUTPUT: rec 12, heap 9
--  OUTPUT: bump okrec 12, heap 9
--  OUTPUT: decl AE 12
--  OUTPUT: rec 18, heap 18
--  OUTPUT: decl okrec 12, heap 9
--  OUTPUT: func okrec 12, heap 9
--  OUTPUT: arr null
--  OUTPUT: arr 7 7 7 7 7
--  OUTPUT: arr 4 4 4
--  OUTPUT: arr 9 4 4
--  OUTPUT: arr 9 9
--  OUTPUT: arr null
--  OUTPUT: arr 5 5 5 5
--  OUTPUT: priv null
--  OUTPUT: priv 7
--  OUTPUT: priv 8
--  OUTPUT: priv null
--  OUTPUT: priv2 null
--  OUTPUT: priv2 a string that is long enough 7
--  OUTPUT: priv2 a string that is long enough 8
--  OUTPUT: priv2 null

--  TEST: run -gnatX0 -gnatVa -gnata
--  WITH: support/opt_inherit_h.ads support/opt_inherit_h.adb
--  VALGRIND
--  SKIP-WITH: -gnatp the checks are part of the test
--  OUTPUT: rec null
--  OUTPUT: rec 3, heap 3
--  OUTPUT: rec 4, heap 8
--  OUTPUT: rec 1, heap 1
--  OUTPUT: rec 6, heap 1
--  OUTPUT: rec 20, heap 20
--  OUTPUT: rec 12, heap 8
--  OUTPUT: rec null
--  OUTPUT: rec 2, heap 2
--  OUTPUT: rec 20, heap 20
--  OUTPUT: rec null
--  OUTPUT: rec 33, heap 33
--  OUTPUT: rec 34, heap 34
--  OUTPUT: rec 35, heap 35
--  OUTPUT: rec 35, heap 35
--  OUTPUT: def 34, heap 33 5, heap 5 7, heap 7
--  OUTPUT: def 34, heap 33 null 7, heap 7
--  OUTPUT: def null 34, heap 33 3, heap 3
--  OUTPUT: rec 54, heap 54
--  OUTPUT: rec 108, heap 108
--  OUTPUT: rec 2, heap 1
--  OUTPUT: rec null
--  OUTPUT: rec 1, heap 1
--  OUTPUT: rec 11, heap 11
--  OUTPUT: def 11, heap 11 5, heap 5 7, heap 7
--  OUTPUT: set AE 180
--  OUTPUT: get AE 9
--  OUTPUT: inc okrec 10, heap 9
--  OUTPUT: getnest AE 10
--  OUTPUT: rec 11, heap 9
--  OUTPUT: rec 12, heap 9
--  OUTPUT: bump okrec 12, heap 9
--  OUTPUT: decl AE 12
--  OUTPUT: rec 18, heap 18
--  OUTPUT: decl okrec 12, heap 9
--  OUTPUT: func okrec 12, heap 9
--  OUTPUT: arr null
--  OUTPUT: arr 7 7 7 7 7
--  OUTPUT: arr 4 4 4
--  OUTPUT: arr 9 4 4
--  OUTPUT: arr 9 9
--  OUTPUT: arr null
--  OUTPUT: arr 5 5 5 5
--  OUTPUT: priv null
--  OUTPUT: priv 7
--  OUTPUT: priv 8
--  OUTPUT: priv null
--  OUTPUT: priv2 null
--  OUTPUT: priv2 a string that is long enough 7
--  OUTPUT: priv2 a string that is long enough 8
--  OUTPUT: priv2 null

with Opt_Inherit_H; with Ada.Text_IO; use Ada.Text_IO; with Ada.Assertions;
procedure Opt_Inherit_Boxed is
   type D is new Opt_Inherit_H.Rec;
   type DP is new Opt_Inherit_H.Rec with Dynamic_Predicate => DP.K < 100;
   package Q is
      type E is new D;
   end Q;
   type R is record L : null or D; M : null or DP; end record;
   type A is new Opt_Inherit_H.Arr;
   type Opt_Inherit_D is new Opt_Inherit_H.Priv;
   type P2 is new Opt_Inherit_H.Priv2;
   O : null or D;
   Al : aliased null or D := Mk (1);
   C : R := (L => Mk (8), M => Mk (9));
   F : null or Q.E;
   Ar : null or A;
   V1 : null or Opt_Inherit_D;
   V2 : null or P2;
   procedure Try (N : String; X : access procedure) is
   begin
      X.all; Put (N & " ok");  Show (C.M);
   exception when Constraint_Error => Put (N & " CE"); Show (C.M);
     when Ada.Assertions.Assertion_Error => Put (N & " AE");
     if C.M = null then Put_Line ("null"); else Put_Line (C.M.K'Image);end if;
   end;
   procedure Opt_Inherit_Boxed is begin Set (C.M, 180); end;
   procedure T3 is begin C.M := Get (180); end;
   procedure T4 is begin Inc (C.M); end;
   procedure T5 is begin Show (DP'(Get (180))); end;
   procedure T6 is X : null or DP := Bump (C.M); begin Show (X);
   X := Bump (C.M); Show (X); end;
   procedure T7 is X : null or DP := Get (180); begin Show (X); end;
   procedure T8 is X : null or DP := Get (18); begin Show (X); end;
   function F9 return null or DP is begin return Get (180); end;
   procedure T9 is begin null; end;
begin
   Show (O); Show (D'(Mk (3))); Show (D'(4, C.L.S));
   Inc (O); Show (O); Inc (O, 5); Show (O);
   Set (O, 20); Show (O); Inc (C.L, 4); Show (C.L); Set (C.L, -1);
   Show (C.L); Set (C.L, 2);
   Two (C.L, O); Show (O); Show (C.L);
   O := Get (-1); Show (O);
   O := Get (33); Show (O);
   Show (Next (O)); Show (Next (Next (O)));  Show (Next (Bump (O)));
   Def (O); Def (O, null);  Def (Y => O, Z => Mk (3));
   O := O + C.L; Show (O);
   Show (O + O);
   Acc (Al'Access); Show (Al);
   Q.Show (F); Q.Inc (F); Q.Show (F); F := Q.Get (11); Q.Show (F); Q.Def (F);
   Try ("set", Opt_Inherit_Boxed'Access); C.M := Mk (9);
   Try ("get", T3'Access);
   Try ("inc", T4'Access);
   Try ("getnest", T5'Access);
   Try ("bump", T6'Access);
   Try ("decl", T7'Access);
   Try ("decl", T8'Access);
   Try ("func", T9'Access);
   Show (Ar); Set (Ar, 7); Show (Ar); Ar := Get (4); Show (Ar);
   Mix (A'(9, 9), Ar); Show (Ar); Ar := null; Mix (A'(9, 9), Ar); Show (Ar);
   Set (Ar, -1); Show (Ar); Show (A'(Get (5)));
   Show (V1); Set (V1, 7); Show (V1); V1 := Get (8); Show (V1);
   V1 := Get (-1); Show (V1);
   Show (V2); Set (V2, 7); Show (V2); V2 := Get (8); Show (V2); Set (V2, -1);
   Show (V2);
end Opt_Inherit_Boxed;
