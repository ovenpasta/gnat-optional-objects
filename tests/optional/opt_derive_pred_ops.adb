--  A type derived, in the private part or body of a package, from an optional
--  subtype with a predicate inherits the operations of the package, which are
--  declared after the subtype

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Derive_Pred_Ops is
   Bad : Natural := 0;

   procedure Check (Id : Integer; OK : Boolean) is
   begin
      if not OK then
         Bad := Bad + 1;
         Put_Line ("wrong:" & Id'Image);
      end if;
   end Check;

   --  The subtype of a type declared with a null inclusion

   package P1 is
      type S is null or range -9 .. 99;
      subtype Sp is S with Dynamic_Predicate => Sp > 1;
      subtype Sr is S range 0 .. 60 with Dynamic_Predicate => Sr /= 3;
      function "+" (A, B : S) return S;
      function "-" (A : not null S) return S;
      procedure Set (X : in out S);
      procedure Go;
   private
      type D is new Sp;
      type E is new Sr range 0 .. 55;
   end P1;

   package body P1 is
      type F is new Sp;
      type G is new F;

      function "+" (A, B : S) return S is (50);
      function "-" (A : not null S) return S is (40);

      procedure Set (X : in out S) is
      begin
         X := 33;
      end Set;

      procedure Go is
         X : D := 7;
         Y : E := 7;
         Z : F := 7;
         T : G := 7;
      begin
         X := X + 2;
         Y := Y + 2;
         Z := Z + 2;
         T := T + 2;
         Check (1, X = 50 and then Y = 50 and then Z = 50 and then T = 50);
         X := -X;
         Y := -Y;
         Z := -Z;
         T := -T;
         Check (2, X = 40 and then Y = 40 and then Z = 40 and then T = 40);
         Set (X);
         Set (Y);
         Set (Z);
         Set (T);
         Check (3, X = 33 and then Y = 33 and then Z = 33 and then T = 33);
      end Go;
   end P1;

   --  The subtypes null or V and null or S, in a generic package

   generic
   package Gen is
      type V is range -9 .. 99;
      subtype S is null or V;
      subtype Sp is null or V with Dynamic_Predicate => Sp > 1;
      subtype Sq is S with Dynamic_Predicate => Sq > 1;
      function "+" (A, B : S) return S;
      procedure Set (X : in out S);
      procedure Go;
   private
      type D is new Sp;
      type E is new Sq;
   end Gen;

   package body Gen is
      type F is new Sq;

      function "+" (A, B : S) return S is (50);

      procedure Set (X : in out S) is
      begin
         X := 33;
      end Set;

      procedure Go is
         X : D := 7;
         Y : E := 7;
         Z : F := 7;
      begin
         X := X + 2;
         Y := Y + 2;
         Z := Z + 2;
         Check (4, X = 50 and then Y = 50 and then Z = 50);
         Set (X);
         Set (Y);
         Set (Z);
         Check (5, X = 33 and then Y = 33 and then Z = 33);
      end Go;
   end Gen;

   package P2 is new Gen;

begin
   P1.Go;
   P2.Go;
   Put_Line (Bad'Image & " wrong");
end Opt_Derive_Pred_Ops;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  0 wrong
