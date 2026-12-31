--  Optional objects (AI22-0152-1) in the GNAT prototype: gnatmake -gnatX0 optional_scalars

with Ada.Text_IO; use Ada.Text_IO;

procedure Optional_Scalars is

   --  Scalar types and subtypes that include null

   type Score is null or range 0 .. 100;
   subtype Passing is Score range 60 .. 100;
   type Grade is (Low, High);
   subtype Opt_Grade is null or Grade;
   subtype Opt_Int is null or Integer;

   --  Composite ones, also with a constraint

   type Item is record
      Id   : Integer;
      Mark : Score;                      --  null by default
   end record;
   subtype Opt_Item is null or Item;
   subtype Name is null or String;
   subtype Code is null or String (1 .. 3);

   --  A private type whose full view includes null

   package Sensors is
      type Reading is private;
      Missing : constant Reading;
      function Measure (V : Integer) return Reading;
      function Text (R : Reading) return String;
   private
      type Reading is null or range -50 .. 150;
      Missing : constant Reading := null;
   end Sensors;

   package body Sensors is
      function Measure (V : Integer) return Reading is (Reading (V));
      function Text (R : Reading) return String is (R'Image);
   end Sensors;

   use Sensors;

   --  A derived type inherits null and the operations

   package Points is
      type Point is null or range 0 .. 1000;
      function Twice (P : Point) return Point is
        (if P = null then null else P + P);
   end Points;

   type Bonus is new Points.Point range 0 .. 100;

   --  A recursive type without access types

   type Node;
   type Node is record
      Value       : Integer;
      Left, Right : null or Node;
   end record;

   function Sum (N : null or Node) return Integer is
     (if N = null then 0 else N.Value + Sum (N.Left) + Sum (N.Right));

   S : Score;
   G : Opt_Grade := High;
   I : Opt_Int;
   T : Opt_Item := (Id => 1, Mark => 75);
   N : Name := "abc";
   C : Code;
   R : Reading;
   B : Bonus := 20;
   Tree : constant Node :=
     (1, Left => Node'(2, null, null), Right => Node'(3, null, null));

   procedure Try (What : String; P : access procedure) is
   begin
      P.all;
      Put_Line (What & ": no exception");
   exception
      when Constraint_Error => Put_Line (What & ": Constraint_Error");
   end Try;

   procedure Add_Null is begin S := S + 1; end Add_Null;
   procedure Too_Long is begin C := "abcd"; end Too_Long;
   procedure Below    is begin S := Passing'(40); end Below;
   procedure Twice_B  is begin B := Twice (Twice (Twice (B))); end Twice_B;
   procedure Test_Null is
      Cond : null or Boolean;
   begin
      if Cond then null; end if;
   end Test_Null;
begin
   Put_Line ("default: " & S'Image & ", " & I'Image & ", " & G'Image);
   Try ("null + 1", Add_Null'Access);
   Try ("if null", Test_Null'Access);
   S := 75;
   Put_Line ("in Passing: " & Boolean'(S in Passing)'Image);
   S := null;
   Put_Line ("null in Passing: " & Boolean'(S in Passing)'Image);
   Try ("Passing'(40)", Below'Access);

   Put_Line ("component: " & T.Mark'Image);
   T := null;
   Put_Line ("record is null: " & Boolean'(T = null)'Image);

   N := "a longer string";
   Put_Line ("string: " & N);
   C := "xyz";
   Try ("4 characters in 1 .. 3", Too_Long'Access);

   Put_Line ("private: " & Text (R) & ", " & Text (Measure (21))
             & ", " & Boolean'(R = Missing)'Image);
   B := Twice (B);
   Put_Line ("derived: " & B'Image);
   Try ("derived, out of range", Twice_B'Access);
   Put_Line ("tree: " & Sum (Tree)'Image);
end Optional_Scalars;
