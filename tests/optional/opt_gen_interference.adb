--  The interference check through an instance: a generic unit holds a
--  reference into the value of an optional object ("null or E", E a formal
--  type) across a call of a formal subprogram, which is user code. A formal
--  subprogram that releases, replaces or moves the owner raises
--  Program_Error "optional object is in use" before anything changes.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;     use Opt_Ctl;

procedure Opt_Gen_Interference is

   generic
      type E is private;
      with procedure Visit (X : in out E);
      with procedure Look (X : E);
   package Holders is
      type Holder is record
         V : null or E;
      end record;
      procedure Update (H : in out Holder);
      procedure Show (H : Holder);
      procedure Each (A : in out Holder; B : Holder);
   end Holders;

   package body Holders is
      procedure Update (H : in out Holder) is
      begin
         Visit (H.V);
      end Update;

      procedure Show (H : Holder) is
      begin
         Look (H.V);
      end Show;

      procedure Each (A : in out Holder; B : Holder) is
         Tmp : null or E := B.V;
      begin
         Visit (Tmp);
         A.V := Tmp'Move;
      end Each;
   end Holders;

   type Rec is record
      Val : C;
      N   : Integer := 0;
   end record;

   G : null or Rec;

   Mode : Integer := 0;

   procedure Visit (X : in out Rec);
   procedure Look (X : Rec);

   package H is new Holders (Rec, Visit, Look);

   GH : H.Holder;

   procedure Visit (X : in out Rec) is
   begin
      case Mode is
         when 1 => GH.V := null;           --  release
         when 2 => GH.V := Rec'(Val => <>, N => 7);  --  replacement
         when 3 => G := GH.V'Move;         --  move
         when others => null;
      end case;
      X.N := X.N + 1;
   end Visit;

   procedure Look (X : Rec) is
   begin
      if Mode = 1 then
         GH.V := null;
      end if;
      Put_Line ("look" & X.N'Image);
   end Look;

   procedure Try (M : Integer; What : String) is
   begin
      Mode := M;
      H.Update (GH);
      Put_Line (What & ": not raised");
   exception
      when Program_Error =>
         Put_Line (What & ": refused, N =" & GH.V.N'Image
                   & " live" & Live'Image);
   end Try;

begin
   GH.V := Rec'(Val => <>, N => 1);
   Mode := 0;
   H.Update (GH);
   H.Show (GH);
   Try (1, "release");
   Try (2, "replace");
   Try (3, "move");
   begin
      Mode := 1;
      H.Show (GH);
      Put_Line ("show: not raised");
   exception
      when Program_Error => Put_Line ("show: refused" & GH.V.N'Image);
   end;
   Mode := 0;
   H.Each (GH, GH);
   H.Show (GH);
   GH.V := null;
   G := null;
   Put_Line ("live" & Live'Image & " errors" & Errors'Image);
end Opt_Gen_Interference;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: look 2
--  OUTPUT: release: refused, N = 2 live 1
--  OUTPUT: replace: refused, N = 2 live 1
--  OUTPUT: move: refused, N = 2 live 1
--  OUTPUT: show: refused 2
--  OUTPUT: look 3
--  OUTPUT: live 0 errors 0
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND
--  OUTPUT: look 2
--  OUTPUT: release: refused, N = 2 live 1
--  OUTPUT: replace: refused, N = 2 live 1
--  OUTPUT: move: refused, N = 2 live 1
--  OUTPUT: show: refused 2
--  OUTPUT: look 3
--  OUTPUT: live 0 errors 0
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  EXPECT-LINE: pinned: 3
--  EXPECT-LINE: rejected: 0
