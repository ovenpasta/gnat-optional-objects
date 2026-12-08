--  Control for tests/optional/opt_variant_recheck.adb (and the access
--  check flavour, seed 100235 / tests/optional/opt_pin_recheck_aggregate.adb):
--  no optional, access types only, built by the pristine compiler:
--  gnatmake -q -f -g stock_variant_check_hoist_pristine_also.adb \
--    -cargs -Bgcc/pristine/
--  valgrind ./stock_variant_check_hoist_pristine_also
--  -> Invalid read at address 0xdeadbeef00 (the discriminant check of
--     GR.Ov, made before the aggregate, is followed by F, which changes the
--     variant; the bits of N are then read as the access value Ov) and
--     Invalid read at address 0x0 (the access checks of G.T.Left made before
--     the aggregate, F2 sets G.T to G.T.Left); STORAGE_ERROR raised.
--  The first is an erroneous execution by RM 3.7.2(4) for a program
--  without optional objects; the second is a stock defect (the name is
--  evaluated partly before and partly after the call). With optional
--  objects, the interference check now makes both checks again where the
--  component or the pointer is used.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions; use Ada.Exceptions;
procedure Stock_Variant_Check_Hoist_Pristine_Also is
   type Leaf is record
      K : Integer := 0;
   end record;
   type Leaf_Acc is access Leaf;
   type Kind is (KA, KB);
   type VRec (D : Kind := KA) is record
      case D is
         when KA => Ov : Leaf_Acc;
         when KB => N : Long_Long_Integer := 7;
      end case;
   end record;
   type Pair is record
      K : Integer;
      L : Leaf;
   end record;
   type Node;
   type NAcc is access Node;
   type Node is record
      L    : Leaf;
      Left : NAcc;
   end record;
   type Holder is record
      T : NAcc;
   end record;
   GR : VRec := (D => KA, Ov => new Leaf'(K => 5));
   G  : Holder := (T => new Node'(L => (K => 1),
                                   Left => new Node'(L => (K => 2),
                                                     Left => null)));
   P  : Pair;
   function F return Integer is
   begin
      GR := (D => KB, N => 16#DEAD_BEEF_00#);
      return 1;
   end F;
   function F2 return Integer is
   begin
      G.T := G.T.Left;
      return 1;
   end F2;
begin
   begin
      P := Pair'(K => F, L => GR.Ov.all);
      Put_Line ("variant: no exception" & P.L.K'Image);
   exception
      when E : others => Put_Line ("variant: " & Exception_Name (E));
   end;
   begin
      P := Pair'(K => F2, L => G.T.Left.L);
      Put_Line ("access: no exception" & P.L.K'Image);
   exception
      when E : others => Put_Line ("access: " & Exception_Name (E));
   end;
end Stock_Variant_Check_Hoist_Pristine_Also;
