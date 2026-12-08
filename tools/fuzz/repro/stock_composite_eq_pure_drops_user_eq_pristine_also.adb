--  Control (fuzz campaign seed 100390, mismatch c0/na): stock GNAT 16.1, no
--  optional object, no -gnatX0. The predefined "=" of Holder composes with
--  the user-defined "=" of the record component type Leaf (RM 4.5.2(24/3)),
--  so the front end builds the composite equality function HolderEQ
--  (exp_ch3.adb, Build_Untagged_Record_Equality) and marks it Is_Pure
--  (Set_Is_Pure (Op)); gigi maps Is_Pure to DECL_PURE_P (GCC "pure"). At
--  -O2 the middle end then takes HolderEQ to write no memory although it
--  calls the user "=" that increments Eq_Count: a call whose result is not
--  needed (exit when at the end of a one-iteration loop) is deleted, and a
--  read of Eq_Count after a call whose result is needed is folded to the
--  value before the call. (Seen only when HolderEQ is not inlined: hence
--  the eight components and several calls; -O2 -fno-inline shows it also
--  with a single component.)
--
--  Commands: gnatmake -q -f -O2 stock_composite_eq_pure_drops_user_eq_pristine_also.adb -cargs -Bgcc/pristine/
--            ./stock_composite_eq_pure_drops_user_eq_pristine_also
--  Actual:   TRUE Eq_Count = 0
--            Eq_Count = 0
--  (the same at -O1)
--  Expected (as with -O0):
--            TRUE Eq_Count = 16
--            Eq_Count = 24
--  The same with the installed compiler, with and without -gnatX0. With
--  optional objects: composite_eq_pure_drops_user_eq.adb.
--  Pre-existing upstream bug (stock 16.1 front end).
with Ada.Text_IO; use Ada.Text_IO;
procedure Stock_Composite_Eq_Pure_Drops_User_Eq_Pristine_Also is
   Eq_Count : Natural := 0;
   type Leaf is record
      K : Integer := 0;
      S : String (1 .. 4) := "leaf";
   end record;
   function "=" (A, B : Leaf) return Boolean;
   type Holder is record
      A, B, C, D, E, F, G, H : Leaf;
   end record;
   GH : Holder;
   B  : Boolean;
   function "=" (A, B : Leaf) return Boolean is
   begin
      Eq_Count := Eq_Count + 1;
      return A.K = B.K and then A.S = B.S;
   end "=";
begin
   B := (GH = GH) and (GH = GH);
   Put_Line (B'Image & " Eq_Count =" & Eq_Count'Image);
   for I in 1 .. 1 loop
      exit when GH /= GH;
   end loop;
   Put_Line ("Eq_Count =" & Eq_Count'Image);
end Stock_Composite_Eq_Pure_Drops_User_Eq_Pristine_Also;
