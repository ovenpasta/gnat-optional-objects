--  Declarations whose object holds a reference to a part of an optional value,
--  possibly through temporaries made by the compiler: the optional object is
--  in use up to the end of the scope (see also opt_pin_decl_released.adb)

with Ada.Finalization;
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Decl_Reference is
   type Bx is record N : Integer; end record;
   type Rec is record A : aliased Bx; S : String (1 .. 3); end record;
   R : null or Rec := Rec'(A => (N => 1), S => "abc");
   type Acc is access all Bx;
   type Ref (D : access Bx) is null record;
   function Id (X : access Bx) return access Bx is (X);
   function Fa (X : in out Bx) return access Bx is (X'Unrestricted_Access);
   function Fr (X : in out Bx) return Ref is (Ref'(D => X'Unrestricted_Access));
   function U (N : Integer) return Integer is begin return N; end U;
   procedure T1 is X : Bx renames Fa (R.A).all; begin R := null; Put_Line ("BAD 1" & X.N'Image); end T1;
   procedure T2 is X : Bx renames Fr (R.A).D.all; begin R := null; Put_Line ("BAD 2" & X.N'Image); end T2;
   procedure T3 is X : constant access Bx := Fa (R.A); begin R := null; Put_Line ("BAD 3" & X.N'Image); end T3;
   procedure T4 is begin for C of R.S loop R := null; Put_Line ("BAD 4"); end loop; end T4;
   procedure T5 is X : constant Ref := Fr (R.A); begin R := null; Put_Line ("BAD 5" & X.D.N'Image); end T5;
   procedure T6 is X : Bx renames Id ((if U (1) = 1 then Fa (R.A) else null)).all; begin R := null; Put_Line ("BAD 6" & X.N'Image); end T6;

   --  The same with limited results, extended returns, concatenations,
   --  implicit dereferences and class-wide objects

   type Tg is tagged record N : Integer; end record;
   type Tacc is access all Tg;
   type Rt is record A : aliased Tg; end record;
   Q : null or Rt;
   type Guard (D : access Tg) is limited null record
     with Implicit_Dereference => D;
   type Lim is limited record P : Tacc; end record;
   type Lims is array (1 .. 2) of Lim;
   type Lc is new Ada.Finalization.Limited_Controlled with record P : Tacc; end record;
   type Accs is array (Positive range <>) of Tacc;
   type Root is tagged record P : Tacc; end record;
   function Lock (X : in out Tg) return Guard is begin return G : Guard (X'Unchecked_Access); end Lock;
   function Fl (X : in out Tg) return Lim is begin return (P => X'Unchecked_Access); end Fl;
   function Fs (X : in out Tg) return Lims is begin return (others => (P => X'Unchecked_Access)); end Fs;
   function Fc (X : in out Tg) return Lc is begin return Z : Lc do Z.P := X'Unchecked_Access; end return; end Fc;
   function Fu (X : in out Tg) return Accs is (1 .. 2 => X'Unchecked_Access);
   function Fw (X : in out Tg) return Root'Class is (Root'(P => X'Unchecked_Access));
   procedure T7 is X : Tg renames Lock (Q.A); begin Q := null; Put_Line ("BAD 7" & X.N'Image); end T7;
   procedure T8 is X : Tg renames Lock (Q.A).D.all; begin Q := null; Put_Line ("BAD 8" & X.N'Image); end T8;
   procedure T9 is X : Integer renames Lock (Q.A).N; begin Q := null; Put_Line ("BAD 9" & X'Image); end T9;
   procedure T10 is X : Tg renames Fl (Q.A).P.all; begin Q := null; Put_Line ("BAD 10" & X.N'Image); end T10;
   procedure T11 is X : Lim renames Fl (Q.A); begin Q := null; Put_Line ("BAD 11" & X.P.N'Image); end T11;
   procedure T12 is X : Tg renames Fs (Q.A) (U (2)).P.all; begin Q := null; Put_Line ("BAD 12" & X.N'Image); end T12;
   procedure T13 is X : Lc renames Fc (Q.A); begin Q := null; Put_Line ("BAD 13" & X.P.N'Image); end T13;
   procedure T14 is X : constant Tacc := Fc (Q.A).P; begin Q := null; Put_Line ("BAD 14" & X.N'Image); end T14;
   procedure T15 is X : Tg renames Accs'(Fu (Q.A) & Fu (Q.A)) (U (3)).all; begin Q := null; Put_Line ("BAD 15" & X.N'Image); end T15;
   procedure T16 is X : Accs renames "&" (Fu (Q.A), Fu (Q.A)); begin Q := null; Put_Line ("BAD 16" & X (1).N'Image); end T16;
   procedure T17 is X : constant Tacc := Accs'(Fu (Q.A) & null) (U (2)); begin Q := null; Put_Line ("BAD 17" & X.N'Image); end T17;
   procedure T18 is X : constant Tacc := Fw (Q.A).P; begin Q := null; Put_Line ("BAD 18" & X.N'Image); end T18;
   procedure T19 is X : Root'Class renames Fw (Q.A); begin Q := null; Put_Line ("BAD 19" & X.P.N'Image); end T19;
   procedure T20 is
      function E return Tacc is begin return X : Tacc := Fu (Q.A) (U (1)) do Q := null; Put_Line ("BAD 20" & X.N'Image); end return; end E;
   begin
      if E = null then null; end if;
   end T20;

   procedure Try (N : Integer) is
   begin
      Q := Rt'(A => (N => N));
      case N is when 1 => T1; when 2 => T2; when 3 => T3; when 4 => T4; when 5 => T5; when 6 => T6;
         when 7 => T7;
         when 8 => T8;
         when 9 => T9;
         when 10 => T10;
         when 11 => T11;
         when 12 => T12;
         when 13 => T13;
         when 14 => T14;
         when 15 => T15;
         when 16 => T16;
         when 17 => T17;
         when 18 => T18;
         when 19 => T19;
         when others => T20;
      end case;
   exception when Program_Error => Put_Line ("raised" & N'Image);
   end Try;
begin for J in 1 .. 20 loop Try (J); end loop; end Opt_Pin_Decl_Reference;

--  TEST: run -gnatX0 -gnatws
--  OUTPUT: raised 1
--  OUTPUT: raised 2
--  OUTPUT: raised 3
--  OUTPUT: raised 4
--  OUTPUT: raised 5
--  OUTPUT: raised 6
--  OUTPUT: raised 7
--  OUTPUT: raised 8
--  OUTPUT: raised 9
--  OUTPUT: raised 10
--  OUTPUT: raised 11
--  OUTPUT: raised 12
--  OUTPUT: raised 13
--  OUTPUT: raised 14
--  OUTPUT: raised 15
--  OUTPUT: raised 16
--  OUTPUT: raised 17
--  OUTPUT: raised 18
--  OUTPUT: raised 19
--  OUTPUT: raised 20

--  TEST: run -gnatX0 -gnatws -O2
--  OUTPUT: raised 1
--  OUTPUT: raised 2
--  OUTPUT: raised 3
--  OUTPUT: raised 4
--  OUTPUT: raised 5
--  OUTPUT: raised 6
--  OUTPUT: raised 7
--  OUTPUT: raised 8
--  OUTPUT: raised 9
--  OUTPUT: raised 10
--  OUTPUT: raised 11
--  OUTPUT: raised 12
--  OUTPUT: raised 13
--  OUTPUT: raised 14
--  OUTPUT: raised 15
--  OUTPUT: raised 16
--  OUTPUT: raised 17
--  OUTPUT: raised 18
--  OUTPUT: raised 19
--  OUTPUT: raised 20
