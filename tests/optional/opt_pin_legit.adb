--  Interference check (pins): legitimate patterns that must keep working
--  with the check on (no spurious Program_Error), with the same results as
--  with the check suppressed (-gnatp): recursive procedures and functions
--  on parts passed by reference, assignments from parts and function results
--  of parts, deep copies, lists, loops over parts whose bodies read or
--  update elements in place or call subprograms, parts passed by reference
--  to subprograms that modify them (also releasing other parts), optional
--  arrays iterated, a container inside an optional object, generics, a
--  user-defined Adjust and "=" that do not touch the structure.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Vectors;
with Opt_Pin_Legit_Ctl; use Opt_Pin_Legit_Ctl;

procedure Opt_Pin_Legit is
   type Vec is array (1 .. 4) of Integer;

   type Tree is record
      Data        : Integer := 0;
      V           : Vec := (others => 0);
      P           : Counted;
      Left, Right : null or Tree;
   end record;

   procedure Insert (T : in out null or Tree; D : Integer) is
   begin
      if T = null then
         T := (Data => D, V => (others => D), others => <>);
      elsif D < T.Data then
         Insert (T.Left, D);
      else
         Insert (T.Right, D);
      end if;
   end Insert;

   function Sum (T : null or Tree) return Integer is
     (if T = null then 0 else T.Data + Sum (T.Left) + Sum (T.Right));

   function Count (T : null or Tree) return Natural is
   begin
      if T = null then
         return 0;
      end if;

      return 1 + Count (T.Left) + Count (T.Right);
   end Count;

   function Leaf (D : Integer) return null or Tree is
     (Tree'(Data => D, others => <>));

   function Twice (D : Integer) return null or Tree is
     (Tree'(Data => 2 * D, Left => Leaf (D), others => <>));

   procedure Bump (I : in out Integer) is
   begin
      I := I + 1;
   end Bump;

   procedure Fill (A : in out Vec; D : Integer) is
   begin
      A := (others => D);
   end Fill;

   procedure Prune (T : in out null or Tree) is
   begin
      T := null;
   end Prune;

   procedure Prune_Right (T : in out Tree) is
   begin
      T.Right := null;
   end Prune_Right;

   function Total (A : Vec) return Integer is
      S : Integer := 0;
   begin
      for E of A loop
         S := S + E;
      end loop;

      return S;
   end Total;

   --  A list

   type Node is record
      Value : Integer;
      Next  : null or Node;
   end record;

   procedure Append (L : in out null or Node; V : Integer) is
   begin
      if L = null then
         L := (Value => V, Next => null);
      else
         Append (L.Next, V);
      end if;
   end Append;

   function Image (L : null or Node) return String is
     (if L = null then "" else L.Value'Image & Image (L.Next));

   function Reverse_List (L : null or Node) return null or Node is
      Result : null or Node;
      Cur    : null or Node := L;
   begin
      while Cur /= null loop
         Result := (Value => Cur.Value, Next => Result);
         Cur := Cur.Next;
      end loop;

      return Result;
   end Reverse_List;

   --  An optional array, a container in an optional object

   type Arr is array (Positive range <>) of Integer;

   package Int_Vectors is new Ada.Containers.Vectors (Positive, Integer);

   type Holder is record
      Items : Int_Vectors.Vector;
      Extra : null or Arr;
   end record;

   --  Records with optional parts in a container

   type Elem is record
      Id : Integer := 0;
      O  : null or Arr;
   end record;

   package Elem_Vectors is new Ada.Containers.Vectors (Positive, Elem);

   --  A generic procedure applied to parts of optional objects

   generic
      with procedure Action (I : in out Integer);
   procedure Apply (A : in out Vec);

   procedure Apply (A : in out Vec) is
   begin
      for E of A loop
         Action (E);
      end loop;
   end Apply;

   procedure Bump_All is new Apply (Bump);

   --  User-defined equality on the payload that only reads

   type Pair is record
      A, B : Integer := 0;
   end record;

   function "=" (L, R : Pair) return Boolean is (L.A = R.A);

   X, Y : null or Tree;
   L, R : null or Node;
   A    : null or Arr;
   H    : null or Holder;
   EV   : Elem_Vectors.Vector;
   P1   : null or Pair;
   P2   : null or Pair;
   S    : Integer;

begin
   for D of Vec'(5, 3, 8, 1) loop
      Insert (X, D);
   end loop;
   Insert (X, 4);
   Insert (X, 9);
   Put_Line ("insert:" & Sum (X)'Image & Count (X)'Image);

   X := Twice (X.Left.Data);
   Put_Line ("function of a part:" & Sum (X)'Image);

   X := Leaf (1);
   X.Left := Leaf (2);
   X.Right := Leaf (3);
   X := X.Right;
   Put_Line ("X := X.Right:" & Sum (X)'Image & Count (X)'Image);

   X := Leaf (1);
   X.Left := Leaf (2);
   Y := X;
   Y.Left.Data := 20;
   X.Left := X;
   Put_Line ("copies:" & Sum (X)'Image & Sum (Y)'Image);

   Bump (X.Left.Data);
   Fill (X.Left.V, 7);
   Bump_All (X.Left.V);
   Put_Line ("by reference:" & X.Left.Data'Image & Total (X.Left.V)'Image);

   S := 0;
   for E of X.Left.V loop
      S := S + E;
      Put (".");
   end loop;
   New_Line;
   for E of X.Left.V loop
      E := E * 2;
      Bump (E);
   end loop;
   Put_Line ("loops over a part:" & S'Image & Total (X.Left.V)'Image);

   X.Right := Leaf (5);
   for E of X.Left.V loop
      if E > 0 then
         Prune (X.Right);
      end if;
   end loop;
   Prune_Right (X.Left);
   Put_Line ("release of other parts:" & Count (X)'Image);

   Prune (X.Left);
   Put_Line ("release through the formal:" & Count (X)'Image);

   for I in 1 .. 4 loop
      Append (L, I);
   end loop;
   L := (Value => 0, Next => L);
   R := Reverse_List (L);
   L := L.Next;
   Put_Line ("list:" & Image (L) & " /" & Image (R));
   L := null;
   R := null;

   A := Arr'(1 .. 5 => 1);
   for E of A loop
      Bump (E);
   end loop;
   S := 0;
   for E of A loop
      S := S + E;
   end loop;
   Put_Line ("optional array:" & S'Image);

   H := Holder'(Items => Int_Vectors.Empty_Vector, Extra => Arr'(1 .. 2 => 3));
   H.Items.Append (1);
   H.Items.Append (2);
   S := 0;
   for I of H.Items loop
      S := S + I + H.Extra (1);
   end loop;
   Put_Line ("container in an optional object:" & S'Image
             & H.Items.Length'Image);

   EV.Append (Elem'(Id => 1, O => Arr'(1 .. 3 => 1)));
   EV.Append (Elem'(Id => 2, O => null));
   EV (2).O := EV (1).O;
   for E of EV loop
      E.O := null;
   end loop;
   Put_Line ("container of records with optional parts:"
             & EV.Length'Image);

   P1 := Pair'(1, 2);
   P2 := Pair'(1, 3);
   Put_Line ("user-defined equality: " & Boolean'Image (P1 = P2));

   Put_Line ("adjustments:" & Adjusted'Image);
   X := null;
   Y := null;
   H := null;
   A := null;
   Put_Line ("live:" & Live'Image);
end Opt_Pin_Legit;

--  TEST: run -gnatX0
--  WITH: support/opt_pin_legit_ctl.ads support/opt_pin_legit_ctl.adb
--  VALGRIND
--  OUTPUT: insert: 30 6
--  OUTPUT: function of a part: 9
--  OUTPUT: X := X.Right: 3 1
--  OUTPUT: copies: 4 21
--  OUTPUT: by reference: 2 32
--  OUTPUT: ....
--  OUTPUT: loops over a part: 32 68
--  OUTPUT: release of other parts: 3
--  OUTPUT: release through the formal: 1
--  OUTPUT: list: 1 2 3 4 / 4 3 2 1 0
--  OUTPUT: optional array: 10
--  OUTPUT: container in an optional object: 9 2
--  OUTPUT: container of records with optional parts: 2
--  OUTPUT: user-defined equality: TRUE
--  OUTPUT: adjustments: 5
--  OUTPUT: live: 0

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_pin_legit_ctl.ads support/opt_pin_legit_ctl.adb
--  VALGRIND
--  OUTPUT: insert: 30 6
--  OUTPUT: function of a part: 9
--  OUTPUT: X := X.Right: 3 1
--  OUTPUT: copies: 4 21
--  OUTPUT: by reference: 2 32
--  OUTPUT: ....
--  OUTPUT: loops over a part: 32 68
--  OUTPUT: release of other parts: 3
--  OUTPUT: release through the formal: 1
--  OUTPUT: list: 1 2 3 4 / 4 3 2 1 0
--  OUTPUT: optional array: 10
--  OUTPUT: container in an optional object: 9 2
--  OUTPUT: container of records with optional parts: 2
--  OUTPUT: user-defined equality: TRUE
--  OUTPUT: adjustments: 5
--  OUTPUT: live: 0

--  TEST: run -gnatX0 -gnatp
--  WITH: support/opt_pin_legit_ctl.ads support/opt_pin_legit_ctl.adb
--  VALGRIND
--  OUTPUT: insert: 30 6
--  OUTPUT: function of a part: 9
--  OUTPUT: X := X.Right: 3 1
--  OUTPUT: copies: 4 21
--  OUTPUT: by reference: 2 32
--  OUTPUT: ....
--  OUTPUT: loops over a part: 32 68
--  OUTPUT: release of other parts: 3
--  OUTPUT: release through the formal: 1
--  OUTPUT: list: 1 2 3 4 / 4 3 2 1 0
--  OUTPUT: optional array: 10
--  OUTPUT: container in an optional object: 9 2
--  OUTPUT: container of records with optional parts: 2
--  OUTPUT: user-defined equality: TRUE
--  OUTPUT: adjustments: 5
--  OUTPUT: live: 0

--  TEST: run -gnatX0 -O2 -gnatp
--  WITH: support/opt_pin_legit_ctl.ads support/opt_pin_legit_ctl.adb
--  VALGRIND
--  OUTPUT: insert: 30 6
--  OUTPUT: function of a part: 9
--  OUTPUT: X := X.Right: 3 1
--  OUTPUT: copies: 4 21
--  OUTPUT: by reference: 2 32
--  OUTPUT: ....
--  OUTPUT: loops over a part: 32 68
--  OUTPUT: release of other parts: 3
--  OUTPUT: release through the formal: 1
--  OUTPUT: list: 1 2 3 4 / 4 3 2 1 0
--  OUTPUT: optional array: 10
--  OUTPUT: container in an optional object: 9 2
--  OUTPUT: container of records with optional parts: 2
--  OUTPUT: user-defined equality: TRUE
--  OUTPUT: adjustments: 5
--  OUTPUT: live: 0
