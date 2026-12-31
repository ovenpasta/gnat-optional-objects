--  Prefixed call of an entry that implements an operation of an interface,
--  with an actual that is a part of an optional object (this made the
--  compiler fail)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Entry_Prefixed_Part is
   type Rec is record
      A : null or Natural;
      B : Integer;
   end record;
   R : null or Rec := Rec'(A => 1, B => 2);

   package Ip is
      type I1 is limited interface;
      procedure E (S : in out I1; X : in out null or Integer) is abstract;
      procedure G (S : in out I1; X : in out Integer) is abstract;
   end Ip;
   use Ip;

   protected type Pt is new I1 with
      overriding entry E (X : in out null or Integer);
      overriding entry G (X : in out Integer);
   end Pt;

   protected body Pt is
      entry E (X : in out null or Integer) when True is
      begin
         X := Integer (X) + 6;
      end E;

      entry G (X : in out Integer) when True is
      begin
         X := Integer (X) + 6;
      end G;
   end Pt;

   task type Tt is new I1 with
      overriding entry E (X : in out null or Integer);
      overriding entry G (X : in out Integer);
   end Tt;

   task body Tt is
   begin
      accept E (X : in out null or Integer) do
         X := Integer (X) + 1;
      end E;
      accept G (X : in out Integer) do
         X := Integer (X) + 1;
      end G;
   end Tt;

   P : Pt;
   T : Tt;
begin
   P.E (R.A);
   P.G (R.B);
   T.E (R.A);
   T.G (R.B);
   Put_Line (Integer'Image (R.A) & R.B'Image);
   R := null;
end Opt_Entry_Prefixed_Part;

--  TEST: run -gnatX0
--  OUTPUT:  8 9
