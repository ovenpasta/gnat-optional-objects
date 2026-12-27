--  Null inclusions of types derived from a private type that is not tagged but
--  whose full view is: the derived type has no full view at all, and its
--  wrapper got no bodies (undefined symbols at link time). Also controlled
--  full views, in one and in several units, and optional components, whose
--  pins froze the type inside the body of Deep_Adjust.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Dtl_H; use Opt_Dtl_H;
with Opt_Dtl_D;
with Opt_Dtl_U;
procedure Opt_Derive_Tagged_Link is

   generic
      type T is private;
      Name : String;
   procedure Check;

   procedure Check is
      type Rec is record F : null or T; end record;
      V       : T;
      X, Y, Z : null or T;
      R, S    : Rec;
   begin
      X := V;
      Y := X;
      X := null;
      Z := Y'Move;
      R := (F => Z);
      S := R;
      R.F := null;

      if X /= null or Y /= null or Z = null or S.F = null then
         Put_Line ("BAD " & Name);
      end if;
   end Check;

   package Local is
      type Tag is new Opt_Dtl_H.Tag;
      type Ctl is new Opt_Dtl_H.Ctl;
      type Has is new Opt_Dtl_H.Has;
      type Ifc is new Opt_Dtl_H.Ifc;
      type Ext is new Opt_Dtl_H.Ext;
   end Local;

   package Twice is
      type Tag is new Local.Tag;
      type Ctl is private;
   private
      type Ctl is new Local.Ctl;
   end Twice;

   type Rec is record
      A : null or Local.Ctl;
      B : null or Local.Has;
      C : null or Twice.Tag;
   end record;

   procedure Direct is
      Vt : Local.Tag;
      Vc : Local.Ctl;
      Vh : Local.Has;
      Vi : Local.Ifc;
      Ve : Local.Ext;
      V2 : Twice.Tag;
      V3 : Twice.Ctl;
      T, T1 : null or Local.Tag := Vt;
      C, C1 : null or Local.Ctl := Vc;
      I, I1 : null or Local.Ifc := Vi;
      E, E1 : null or Local.Ext := Ve;
      D, D1 : null or Twice.Ctl := V3;
      R, S  : Rec := (Vc, Vh, V2);
   begin
      T1 := T;  T := null;
      C1 := C;  C := null;
      I1 := I;  I := null;
      E1 := E;  E := null;
      D1 := D;  D := null;
      S := R;   R := (null, null, null);

      if T1 = null or C1 = null or I1 = null or E1 = null or D1 = null
        or S.A = null or S.B = null or S.C = null
      then
         Put_Line ("BAD direct");
      end if;
   end Direct;

   procedure Units is
      Vt : Opt_Dtl_D.Tag;
      V2 : Opt_Dtl_D.Tag2;
      Vc : Opt_Dtl_D.Ctl;
      V3 : Opt_Dtl_D.Ctl2;
      T  : Opt_Dtl_D.Opt_Tag := Vt;
      T2 : null or Opt_Dtl_D.Tag2 := V2;
      C  : null or Opt_Dtl_D.Ctl := Vc;
      C2 : Opt_Dtl_D.Opt_Ctl2 := V3;
   begin
      Opt_Dtl_U.T := T;
      Opt_Dtl_U.T2 := T2;
      Opt_Dtl_U.C := C;
      Opt_Dtl_U.C2 := C2;
      T := null;
      C := null;

      declare
         use Opt_Dtl_D;
      begin
         if Opt_Dtl_U.T = null or Opt_Dtl_U.C = null or Opt_Dtl_U.T2 = null
           or Opt_Dtl_U.C2 = null
         then
            Put_Line ("BAD units");
         end if;
      end;

      Opt_Dtl_U.C := null;
      Opt_Dtl_U.C2 := null;
   end Units;

   procedure Check_1 is new Check (Local.Tag, "1");
   procedure Check_2 is new Check (Local.Ctl, "2");
   procedure Check_3 is new Check (Opt_Dtl_D.Ctl2, "3");
   procedure Check_4 is new Check (Opt_Dtl_H.Has, "4");
begin
   Check_1;
   Check_2;
   Check_3;
   Check_4;
   Direct;
   Units;
   Put_Line (Boolean'Image (Adjusted > 0 and Finalized > Adjusted));
end Opt_Derive_Tagged_Link;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_dtl_h.ads support/opt_dtl_h.adb support/opt_dtl_d.ads support/opt_dtl_u.ads
--  VALGRIND
--  OUTPUT: TRUE

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_dtl_h.ads support/opt_dtl_h.adb support/opt_dtl_d.ads support/opt_dtl_u.ads
--  OUTPUT: TRUE

--  TEST: run -gnatX0 -O2 -gnatN
--  WITH: support/opt_dtl_h.ads support/opt_dtl_h.adb support/opt_dtl_d.ads support/opt_dtl_u.ads
--  OUTPUT: TRUE

--  TEST: run -gnatX0 -gnatVa -gnata
--  WITH: support/opt_dtl_h.ads support/opt_dtl_h.adb support/opt_dtl_d.ads support/opt_dtl_u.ads
--  OUTPUT: TRUE
