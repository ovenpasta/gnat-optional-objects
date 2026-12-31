--  Constructs whose profile or declaration is copied and analyzed again:
--  "not null S" keeps its meaning, also where the name of its scalar subtype
--  is not visible or is hidden

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Not_Null_Copies_P;

procedure Opt_Not_Null_Copies is
   package P renames Opt_Not_Null_Copies_P;
   package Q is
      type Num is range -100 .. 100;
      subtype Opt_Num is null or Num;
   end Q;
   type Num is (Hidden);
   use type Q.Num;
   subtype Integer is null or Standard.Integer;

   type Tab is array (1 .. 3) of not null Integer range 1 .. 10;
   type Opt_Tab is array (1 .. 3) of Integer range 1 .. 10;

   procedure Check (S : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAIL " & S);
      end if;
   end Check;

   --  Anonymous access-to-subprogram parameters, with and without a spec

   procedure Apply (F : access function (X : not null Q.Opt_Num)
                                 return not null Q.Opt_Num;
                    X : not null Q.Opt_Num;
                    R : out not null Q.Opt_Num);
   procedure Apply (F : access function (X : not null Q.Opt_Num)
                                 return not null Q.Opt_Num;
                    X : not null Q.Opt_Num;
                    R : out not null Q.Opt_Num) is
   begin
      R := F (X);
   end Apply;
   function Inc (X : not null Q.Opt_Num) return not null Q.Opt_Num is (X + 1);
   procedure Nop (X : not null Q.Opt_Num) is null;
   function Suc (X : not null Q.Opt_Num) return not null Q.Opt_Num
     renames Q.Num'Succ;

   --  Preconditions, default expressions, declare expressions

   function Half (X : not null Integer := 8) return not null Integer is
     (declare
         Y : constant not null Integer := X;
      begin
         Y / 2)
     with Pre => X mod 2 = 0, Post => Half'Result * 2 = X;

   generic
      type T is private;
      with function F (X : not null Q.Opt_Num) return T;
      with procedure N (X : not null Q.Opt_Num) is null;
   function Gen (X : not null Q.Opt_Num) return T;
   function Gen (X : not null Q.Opt_Num) return T is
   begin
      N (X);
      return F (X);
   end Gen;
   function Gi is new Gen (Q.Num, Inc);
   function Gs is new Gen (Q.Num, Q.Num'Succ);

   protected type Buf (Size : Standard.Integer) is
      entry Put (Boolean range False .. True) (X : not null Q.Opt_Num);
      procedure Get (X : in out not null Q.Opt_Num);
   private
      V : not null Q.Opt_Num := 1;
   end Buf;
   protected body Buf is
      entry Put (for B in Boolean range False .. True) (X : not null Q.Opt_Num)
        when B is
      begin
         V := X;
      end Put;
      procedure Get (X : in out not null Q.Opt_Num) is
      begin
         X := V;
      end Get;
   end Buf;

   B  : Buf (1);
   N  : Q.Num;
   O  : Q.Opt_Num;
   T  : Tab := (1, 2, 3);
   U  : Opt_Tab := (1, null, 3);
   R  : P.Rec;
   S  : P.Shape;
   C  : P.Child;
   I  : Standard.Integer := 0;
begin
   Apply (Inc'Access, 3, N);
   Check ("apply", N = 4);
   Nop (N);
   Check ("suc", Suc (N) = 5 and then Gi (N) = 5 and then Gs (N) = 5);
   Check ("half", Half = 4 and then Half (4) = 2);
   B.Put (True) (7);
   B.Get (N);
   Check ("buf", N = 7);
   for X of T loop
      I := I + X;
   end loop;
   for X : Integer range 1 .. 10 of U loop
      if X /= null then
         I := I + Standard.Integer (X);
      end if;
   end loop;
   Check ("loop", I = 10);
   Check ("lib", R.A = 1 and then R.B = null and then R.C = 2
                 and then P.V = null and then P.W = 3);
   P.Set (S, 5);
   Check ("tagged", P.W = 5 and then S.Get (3) = 3 and then C.Get (3) = 4
                    and then P.Shape'Class (C).Get (3) = 4);
   S.Nothing (1);
   Check ("inline", P.Inl (3, 4) = 7 and then P.Inl (3, null) = 3);
   P.Sep (9, I);
   Check ("separate", I = 9);
   begin
      B.Put (True) (O);
      Put_Line ("FAIL entry");
   exception
      when Constraint_Error => Put_Line ("entry");
   end;
   begin
      P.V := 11;
      Put_Line ("FAIL lib");
   exception
      when Constraint_Error => Put_Line ("lib");
   end;
   begin
      I := P.Inl (3, 11);
      Put_Line ("FAIL call");
   exception
      when Constraint_Error => Put_Line ("call");
   end;
   begin
      Apply (Inc'Access, O, N);
      Put_Line ("FAIL access");
   exception
      when Constraint_Error => Put_Line ("access");
   end;
end Opt_Not_Null_Copies;

--  TEST: run -gnatX0 -gnatws -gnata
--  WITH: support/opt_not_null_copies_p.ads support/opt_not_null_copies_p.adb support/opt_not_null_copies_p-sep.adb
--  OUTPUT: entry
--  OUTPUT: lib
--  OUTPUT: call
--  OUTPUT: access

--  TEST: run -gnatX0 -gnatws -gnata -O2 -gnatn
--  WITH: support/opt_not_null_copies_p.ads support/opt_not_null_copies_p.adb support/opt_not_null_copies_p-sep.adb
--  OUTPUT: entry
--  OUTPUT: lib
--  OUTPUT: call
--  OUTPUT: access

--  TEST: run -gnatX0 -gnatws -gnata -gnatVa
--  WITH: support/opt_not_null_copies_p.ads support/opt_not_null_copies_p.adb support/opt_not_null_copies_p-sep.adb
--  OUTPUT: entry
--  OUTPUT: lib
--  OUTPUT: call
--  OUTPUT: access

--  TEST: run -gnatX0 -gnatws -O2 -gnatN
--  WITH: support/opt_not_null_copies_p.ads support/opt_not_null_copies_p.adb support/opt_not_null_copies_p-sep.adb
--  OUTPUT: entry
--  OUTPUT: lib
--  OUTPUT: call
--  OUTPUT: access
