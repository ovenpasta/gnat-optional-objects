--  A user-defined equality gets the operands of V = X in the order of the
--  source, each of them evaluated once (scalar, record and array types)

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Scalar_Eq_Order is
   package P is
      type T is range -10 .. 10;
      function "=" (L, R : T) return Boolean is
        (Integer (L) = Integer (R) + 1);
      type Rec is record
         A : Integer;
      end record;
      function "=" (L, R : Rec) return Boolean is (L.A = R.A + 1);
      type Arr is array (1 .. 2) of Integer;
      function "=" (L, R : Arr) return Boolean is (L (1) = R (1) + 1);
   end P;
   use P;

   X, N   : null or T := 1;
   V      : T := 2;
   XR     : null or Rec := Rec'(A => 1);
   VR     : Rec := (A => 2);
   XA     : null or Arr := Arr'(1, 1);
   VA     : Arr := (2, 2);
   Calls  : Natural := 0;

   function Opt (I : Integer) return null or T is
   begin
      Calls := Calls + 1;
      return T (I);
   end Opt;

   function Val (I : Integer) return T is
   begin
      Calls := Calls + 100;
      return T (I);
   end Val;

   procedure Check (Name : String; Value, Expected : Boolean) is
   begin
      if Value /= Expected then
         Put_Line ("wrong: " & Name);
      end if;
   end Check;

begin
   N := null;
   Check ("V = X", V = X, True);
   Check ("X = V", X = V, False);
   Check ("V /= X", V /= X, False);
   Check ("X /= V", X /= V, True);
   Check ("2 = X", 2 = X, True);
   Check ("X = 0", X = 0, True);
   Check ("V = N", V = N, False);
   Check ("V /= N", V /= N, True);
   Check ("VR = XR", VR = XR, True);
   Check ("XR = VR", XR = VR, False);
   Check ("VR /= XR", VR /= XR, False);
   Check ("XR /= VR", XR /= VR, True);
   Check ("VA = XA", VA = XA, True);
   Check ("XA = VA", XA = VA, False);
   Check ("VA /= XA", VA /= XA, False);
   Check ("Val = Opt", Val (2) = Opt (1), True);
   Put_Line (Calls'Image);
   Check ("Opt = Val", Opt (2) = Val (1), True);
   Put_Line (Calls'Image);
   Check ("Opt /= Val", Opt (1) /= Val (2), True);
   Put_Line (Calls'Image);
end Opt_Scalar_Eq_Order;

--  TEST: run -gnatX0
--  OUTPUT:  101
--  OUTPUT:  202
--  OUTPUT:  303

--  TEST: run -gnatX0 -O2
--  OUTPUT:  101
--  OUTPUT:  202
--  OUTPUT:  303

--  TEST: run -gnatX0 -gnatVa
--  OUTPUT:  101
--  OUTPUT:  202
--  OUTPUT:  303
