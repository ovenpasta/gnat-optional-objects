--  The forms of "null or S", S a constrained or renamed composite subtype,
--  that were rejected in opt_*_reject*.adb before they were supported

with Ada.Text_IO;  use Ada.Text_IO;
with Opt_Xu_Kinds; use Opt_Xu_Kinds;

procedure Opt_Constr_Comp_Forms is
   subtype OS is null or String;
   subtype G is OS (1 .. 5);

   type R is record
      H : OS (1 .. 5);
   end record;
   type T is array (1 .. 2) of OS (1 .. 5);

   type Vector is array (Positive range <>) of Integer;
   subtype Vec5 is Vector (1 .. 5);
   subtype Rec2 is R;
   type Variant (B : Boolean := True) is null record;
   subtype V_True is Variant (True);

   generic
      type E (<>) is private;
   package GP is
      type Node is record
         V : null or E;
      end record;
      function Is_Null (N : Node) return Boolean is (N.V = null);
      function Create (V : E) return Node is ((V => V));
   end GP;

   package I4 is new GP (Rec2);
   subtype S5 is String (1 .. 5);
   package I5 is new GP (S5);

   function Five (First : Positive) return OS is
      S : constant String (First .. First + 4) := "fives";
   begin
      return S;
   end Five;

   E1 : OS (1 .. 5);
   E2 : G := Five (3);
   E3 : R := (H => Five (4));
   E4 : T := (Five (5), null);
   E5 : null or Vector (1 .. 3) := (7, 8, 9);
   E6 : null or Vec5 := (others => 6);
   E7 : null or Rec2 := (H => "seven");
   E8 : null or V_True := (B => True);
   Vr : Variant := (B => False);
   X1 : null or Opt_Xu_Kinds.Sub := (I => 11);
   X2 : null or Vec3 := (1, 2, 3);
   N3 : I5.Node;
   N4 : I4.Node := I4.Create (E3);
   N5 : I5.Node := I5.Create (String'(Five (2)));

   procedure Show (X : G) is
   begin
      if X = null then
         Put_Line ("null");
      else
         Put_Line (X'First'Image & X'Last'Image & " " & String'(X));
      end if;
   end Show;
begin
   Show (E1);
   Show (E2);
   Show (E3.H);
   Show (E4 (1));
   Show (E4 (2));
   Put_Line (E5 (3)'Image & E6 (5)'Image & E6'Length'Image);
   Show (E7.H);
   Put_Line (X1.I'Image & X2 (3)'Image);
   Put_Line (I5.Is_Null (N3)'Image & I4.Is_Null (N4)'Image
             & I5.Is_Null (N5)'Image);
   N3 := I5.Create (String'(Five (6)));
   Show (N3.V);
   Show (N5.V);

   for K in 1 .. 5 loop
      begin
         case K is
            when 1 => E1 := "four";
            when 2 => E3.H := "sixsix";
            when 3 => E4 (2) := "abc";
            when 4 => X2 := Vec'(1, 2);
            when others => E8 := Vr;
         end case;
         Put_Line ("no exception" & K'Image);
      exception
         when Constraint_Error =>
            Put_Line ("CE" & K'Image);
      end;
   end loop;

   E8 := null;
   E5 := null;
   Put_Line (Boolean'Image (E8 = null) & Boolean'Image (E5 = null));
end Opt_Constr_Comp_Forms;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_xu_kinds.ads support/opt_xu_kinds.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT:  1 5 fives
--  OUTPUT:  1 5 fives
--  OUTPUT:  1 5 fives
--  OUTPUT: null
--  OUTPUT:  9 6 5
--  OUTPUT:  1 5 seven
--  OUTPUT:  11 3
--  OUTPUT: TRUEFALSEFALSE
--  OUTPUT:  1 5 fives
--  OUTPUT:  1 5 fives
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: TRUETRUE

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  WITH: support/opt_xu_kinds.ads support/opt_xu_kinds.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT:  1 5 fives
--  OUTPUT:  1 5 fives
--  OUTPUT:  1 5 fives
--  OUTPUT: null
--  OUTPUT:  9 6 5
--  OUTPUT:  1 5 seven
--  OUTPUT:  11 3
--  OUTPUT: TRUEFALSEFALSE
--  OUTPUT:  1 5 fives
--  OUTPUT:  1 5 fives
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: TRUETRUE
