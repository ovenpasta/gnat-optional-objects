--  Constrained subtypes of null or a composite type declared in another unit,
--  as generic actuals, in containers, and of matrices and tagged records

with Ada.Containers.Vectors;
with Ada.Text_IO;         use Ada.Text_IO;
with Opt_Constr_Comp_Lib; use Opt_Constr_Comp_Lib;

procedure Opt_Constr_Comp_Unit is
   subtype OS is null or String;
   subtype S3 is String (1 .. 3);
   subtype O3 is null or String (1 .. 3);

   function Mk (First : Integer; S : String) return OS is
      T : constant String (First .. First + S'Length - 1) := S;
   begin
      return T;
   end Mk;

   procedure Show (Label : String; X : OS) is
   begin
      if X = null then
         Put_Line (Label & " null");
      else
         Put_Line
           (Label & X'First'Image & X'Last'Image & " " & String'(X));
      end if;
   end Show;

   --  The actual is a constrained subtype

   generic
      type T is private;
   package Holder is
      X : null or T;
      procedure Set (V : null or T);
   end Holder;

   package body Holder is
      procedure Set (V : null or T) is
      begin
         X := V;
      end Set;
   end Holder;

   --  The actual includes null

   generic
      type T is private;
   procedure Swap (A, B : in out T);

   procedure Swap (A, B : in out T) is
      C : constant T := A;
   begin
      A := B;
      B := C;
   end Swap;

   --  The constraint is in the generic unit

   generic
      type T is new String;
   package Fixed is
      X : null or T (1 .. 3);
      procedure Set (V : T);
   end Fixed;

   package body Fixed is
      procedure Set (V : T) is
      begin
         X := V;
      end Set;
   end Fixed;

   package H3 is new Holder (S3);
   procedure Swap_3 is new Swap (O3);
   package F3 is new Fixed (String);
   package Vectors is new Ada.Containers.Vectors (Positive, O3);

   type Matrix is array (Integer range <>, Integer range <>) of Integer;
   A : null or Matrix (1 .. 2, 1 .. 2) := ((1, 2), (3, 4));
   B : null or Matrix := Matrix'(5 => (7 => 5, 8 => 6), 6 => (7 => 7, 8 => 8));

   type Tag (D : Integer) is tagged record
      Z : Integer;
   end record;
   T0 : null or Tag := Tag'(5, 1);
   T5 : null or Tag (5);

   P5   : O5;
   X, Y : O3;
   V    : Vectors.Vector;
   N    : Node;
begin
   Show ("Glob", Glob);
   Show ("Def", Def);
   Glob := Mk (7, "xyz");
   Show ("Glob", Glob);

   H3.Set (Mk (4, "abc"));
   Show ("H3", H3.X);
   X := "one";
   Y := "two";
   Swap_3 (X, Y);
   Show ("X", X);
   Show ("Y", Y);
   F3.Set (Mk (4, "fix"));
   Show ("F3", String'(String (F3.X)));

   V.Append (Mk (5, "vec"));
   V.Append (null);
   Show ("V (1)", V (1));
   Show ("V (2)", V (2));

   A := B;
   Put_Line ("A" & A'First (1)'Image & A'Last (2)'Image & A (2, 1)'Image);
   A := (others => (others => 9));
   Put_Line ("A" & A (2, 2)'Image);

   T5 := T0;
   Put_Line ("T5" & T5.Z'Image);
   P5 := Make (5);
   Put_Line ("P5" & Value (P5)'Image);
   N := Link (Link (N, Mk (3, "n1.")), Mk (9, "n2."));
   Show ("N", Text (N));

   for K in 1 .. 7 loop
      begin
         case K is
            when 1 => Glob := "ab";
            when 2 => H3.Set (Mk (1, "four"));
            when 3 => V (1) := Mk (1, "four");
            when 4 => A := Matrix'(1 => (1, 2, 3));
            when 5 => T0 := Tag'(4, 1); T5 := T0;
            when 6 => P5 := Make (4);
            when others => N := Link (N, "four");
         end case;
         Put_Line ("no exception" & K'Image);
      exception
         when Constraint_Error =>
            Put_Line ("CE" & K'Image);
      end;
   end loop;
end Opt_Constr_Comp_Unit;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_constr_comp_lib.ads support/opt_constr_comp_lib.adb
--  VALGRIND
--  OUTPUT: Glob 1 3 lib
--  OUTPUT: Def 1 2 ab
--  OUTPUT: Glob 1 3 xyz
--  OUTPUT: H3 1 3 abc
--  OUTPUT: X 1 3 two
--  OUTPUT: Y 1 3 one
--  OUTPUT: F3 1 3 fix
--  OUTPUT: V (1) 1 3 vec
--  OUTPUT: V (2) null
--  OUTPUT: A 1 2 7
--  OUTPUT: A 9
--  OUTPUT: T5 1
--  OUTPUT: P5 7
--  OUTPUT: N 1 3 n2.
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  WITH: support/opt_constr_comp_lib.ads support/opt_constr_comp_lib.adb
--  VALGRIND
--  OUTPUT: Glob 1 3 lib
--  OUTPUT: Def 1 2 ab
--  OUTPUT: Glob 1 3 xyz
--  OUTPUT: H3 1 3 abc
--  OUTPUT: X 1 3 two
--  OUTPUT: Y 1 3 one
--  OUTPUT: F3 1 3 fix
--  OUTPUT: V (1) 1 3 vec
--  OUTPUT: V (2) null
--  OUTPUT: A 1 2 7
--  OUTPUT: A 9
--  OUTPUT: T5 1
--  OUTPUT: P5 7
--  OUTPUT: N 1 3 n2.
--  OUTPUT: CE 1
--  OUTPUT: CE 2
--  OUTPUT: CE 3
--  OUTPUT: CE 4
--  OUTPUT: CE 5
--  OUTPUT: CE 6
--  OUTPUT: CE 7
