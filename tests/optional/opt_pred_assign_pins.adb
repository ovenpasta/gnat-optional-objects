--  The predicate of the target is checked on a source that is a part of the
--  target: the check must not keep in use the value that is replaced. Also
--  for target names, and if the predicate changes the objects.

with Ada.Assertions; use Ada.Assertions;
with Ada.Text_IO;    use Ada.Text_IO;
procedure Opt_Pred_Assign_Pins is
   pragma Assertion_Policy (Check);

   type Node;
   type Node is record
      K : Integer := 0;
      L : null or Node;
   end record;
   subtype O is null or Node;

   Release_Target : Boolean := False;

   function Ok (X : O) return Boolean;
   subtype S is O with Dynamic_Predicate => Ok (S);

   type Holder is record
      F : S;
      G : null or Node;
   end record;
   type Arr is array (1 .. 3) of S;

   X : S;
   H : null or Holder;
   A : Arr;
   N : Natural := 0;

   function Ok (X : O) return Boolean is
   begin
      if Release_Target then
         Release_Target := False;
         Opt_Pred_Assign_Pins.X := null;
      end if;

      return X = null or else X.K /= 7;
   end Ok;

   function Id (I : Integer) return Integer is
   begin
      N := N + 1;
      return I;
   end Id;

   procedure Next (Z : in out S) is
   begin
      Z := Z.L;
   end Next;

   function Img (Z : O) return String is
     (if Z = null then " null" else Z.K'Image & Img (Z.L));

   procedure Show (Name : String) is
   begin
      Put_Line (Name & ":" & Img (X) & " /" & Img (H.F) & " /" & Img (A (2)));
      X := Node'(1, Node'(2, Node'(7, null)));
      H := Holder'(F => X, G => Node'(5, null));
      A := (others => X);
   end Show;

begin
   H := Holder'(null, null);
   Show ("start");

   X   := X.L;
   H.F := H.F.L;
   A (Id (2)) := A (2).L;
   Show ("part");

   X   := @.L;
   H.F := @.L;
   A (Id (2)) := @.L;
   Show ("target name");

   X   := (@ with delta K => @.K + 1);
   H.F := (@ with delta K => 9);
   A (Id (2)) := (@ with delta K => @.K * 5);
   Show ("delta");

   X   := (if @.K = 1 then @.L else @);
   H.F := (if @.K = 1 then @ else @.L);
   A (Id (2)) := Node'(@.K + 1, @);
   Show ("conditional");

   Next (X);
   H.F := H.G;
   A (2) := A (2).L'Move;
   Show ("other");

   begin
      X := X.L.L;
   exception
      when Assertion_Error => Put_Line ("X failed");
   end;
   begin
      H.F := H.F.L.L'Move;
   exception
      when Assertion_Error => Put_Line ("H.F failed");
   end;
   begin
      Next (A (2));
      A (Id (2)) := @.L;
   exception
      when Assertion_Error => Put_Line ("A failed");
   end;
   Show ("failed");

   Release_Target := True;
   X := H.F;
   Show ("released");
   Put_Line (N'Image);
end Opt_Pred_Assign_Pins;

--  TEST: run -gnatX0 -gnatws
--  VALGRIND
--  OUTPUT: start: null / null / null
--  OUTPUT: part: 2 7 null / 2 7 null / 2 7 null
--  OUTPUT: target name: 2 7 null / 2 7 null / 2 7 null
--  OUTPUT: delta: 2 2 7 null / 9 2 7 null / 5 2 7 null
--  OUTPUT: conditional: 2 7 null / 1 2 7 null / 2 1 2 7 null
--  OUTPUT: other: 2 7 null / 5 null / 2 7 null
--  OUTPUT: X failed
--  OUTPUT: H.F failed
--  OUTPUT: A failed
--  OUTPUT: failed: 1 2 7 null / 1 2 null / 2 7 null
--  OUTPUT: released: 1 2 7 null / 1 2 7 null / 1 2 7 null
--  OUTPUT:  5
--  TEST: run -gnatX0 -gnatws -O2
--  VALGRIND
--  OUTPUT: start: null / null / null
--  OUTPUT: part: 2 7 null / 2 7 null / 2 7 null
--  OUTPUT: target name: 2 7 null / 2 7 null / 2 7 null
--  OUTPUT: delta: 2 2 7 null / 9 2 7 null / 5 2 7 null
--  OUTPUT: conditional: 2 7 null / 1 2 7 null / 2 1 2 7 null
--  OUTPUT: other: 2 7 null / 5 null / 2 7 null
--  OUTPUT: X failed
--  OUTPUT: H.F failed
--  OUTPUT: A failed
--  OUTPUT: failed: 1 2 7 null / 1 2 null / 2 7 null
--  OUTPUT: released: 1 2 7 null / 1 2 7 null / 1 2 7 null
--  OUTPUT:  5
