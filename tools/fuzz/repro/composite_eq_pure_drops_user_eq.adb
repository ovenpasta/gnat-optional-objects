--  Fuzzer finding (seed 100390, mismatch c0/na: the Eq_Count field of the
--  "ctl" lines is 16 in c0 and 0 at -O2), reduced. The statement is
--  "exit when GH /= GH;" at the end of a one-iteration loop. Holder has a
--  variant record component, so the front end builds the composite equality
--  HolderEQ (stock code, exp_ch3.adb Build_Untagged_Record_Equality) and
--  marks it Is_Pure (GCC "pure"); it calls VRecEQ, then the equality of the
--  optional (LeafNIE), then the user "=" on Leaf, which counts. At -O2 the
--  call of HolderEQ, whose result is not needed, is deleted, so the user
--  "=" is never called.
--
--  Commands: gnatmake -q -f -gnatX0 -O2 composite_eq_pure_drops_user_eq.adb
--            ./composite_eq_pure_drops_user_eq
--  Actual:   Eq_Count = 0
--            Eq_Count = 0
--  Expected (as with -O0): Eq_Count = 9
--                          Eq_Count = 18
--  Not caused by optional objects: stock GNAT 16.1 does the same without
--  them (stock_composite_eq_pure_drops_user_eq_pristine_also.adb).
with Ada.Text_IO; use Ada.Text_IO;
procedure Composite_Eq_Pure_Drops_User_Eq is
   Eq_Count : Natural := 0;
   type Leaf is record
      K : Integer := 0;
      S : String (1 .. 4) := "leaf";
   end record;
   function "=" (A, B : Leaf) return Boolean;
   subtype OLeaf is null or Leaf;
   type VRec (D : Boolean := True) is record
      case D is
         when True  => Ov : OLeaf := Leaf'(others => <>);
         when False => null;
      end case;
   end record;
   type Holder is record
      A, B, C, D, E, F, G, H : OLeaf := Leaf'(others => <>);
      R : VRec;
   end record;
   GH : Holder;
   function "=" (A, B : Leaf) return Boolean is
   begin
      Eq_Count := Eq_Count + 1;
      return A.K = B.K and then A.S = B.S;
   end "=";
begin
   for I in 1 .. 1 loop
      exit when GH /= GH;
   end loop;
   Put_Line ("Eq_Count =" & Eq_Count'Image);
   for I in 1 .. 1 loop
      exit when GH /= GH;
   end loop;
   Put_Line ("Eq_Count =" & Eq_Count'Image);
end Composite_Eq_Pure_Drops_User_Eq;
