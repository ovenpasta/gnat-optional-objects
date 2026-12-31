--  The null check of an operand is made where the operand is evaluated: not
--  if a condition, a contract or a predicate excludes null first, even if the
--  operand is a constant that is statically null (Static_Null)

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Predef_Ops_Guard is
   subtype Limit is null or Integer
     with Dynamic_Predicate => Limit = null or else Limit > 3;

   type Vec is array (1 .. 4) of null or Integer;

   type Rec is record
      Lo, Hi : null or Integer;
      Len    : Integer := 1;
   end record
     with Dynamic_Predicate =>
       (if Rec.Lo /= null and then Rec.Hi /= null
        then Rec.Lo + Rec.Len = Rec.Hi + 1);

   V : constant Vec := (3, null, 8, null);

   function Larger (A, B : null or Integer) return Boolean
   is (A /= null and then (B = null or else A > B))
   with Post => (if A = null then not Larger'Result);

   function Sum (X : Vec) return Integer is
      R : Integer := 0;
   begin
      for E of X loop
         if E /= null then
            R := R + E;
         end if;
      end loop;

      return R;
   end Sum;

   function Next (X : null or Integer) return null or Integer
   is (if X = null then null else X + 1)
   with Pre => X = null or else X < 100;

   function Strict
     (X : null or Integer; Y : null or Integer := V (1) * 2) return Integer
   is (X - Y)
   with Pre => X > 0;

   procedure Def (L : Limit) is
      R : Rec;
   begin
      R := (L, null, 5);
      R := (L, L + 4, 5);
      R.Hi := R.Lo;
      Put_Line ("bounds" & Integer'Image (Integer (R.Hi)));
      R := (L, L, 5);
      Put_Line ("not raised");
   exception
      when Constraint_Error => Put_Line ("null");
      when others           => Put_Line ("predicate");
   end Def;

   procedure Static_Null;
   --  Conditions on constants whose value is statically null

   procedure Static_Null is
      Max    : constant null or Integer := null;
      type W is null or range 1 .. 9;
      Max_W  : constant W := null;
      Max_F  : constant null or Float := null;
      Is_Nul : constant Boolean := Max = null;
      One    : Integer := 1;

      type Ints is array (1 .. 2) of Integer;

      A : Integer := (if Max = null then 100 else Max + 1);
      B : constant Integer := (if Max /= null then Max + 1 else 101);
      C : Integer :=
        (if One = 2 then 1
         elsif Max /= null then Max * 2
         elsif Max_W = null then 102
         else Integer (Max_W + 1));
      D : Integer := (if Is_Nul then 103 else 3 - Max);
      E : Integer := (case Is_Nul is when True => 104, when False => -Max);
      F : Integer :=
        (declare
            Unset : constant Boolean := Max = null;
         begin
            (if Unset then 105 else Max + 1));
      G : Float := (if Max_F = null then 1.0 else Max_F * 2.0);
      S : Integer :=
        (if Max = null then 110
         else (declare
                  T : constant Integer := Max + 1;
                  U : constant Integer := T + Max;
               begin
                  U * Max));
      H : Ints := (for J in 1 .. 2 => (if Is_Nul then J else Max + 1));

      L : Boolean := Max /= null and then Max > 3;
      M : Boolean := Max = null or else Max > 3;
      O : Boolean := not (Max /= null and then (Max + 1 > 3 or Max < 2));
      P : Boolean := (if Max /= null then Max > 3);
      Q : Boolean := (for all J in 1 .. 3 => Max = null or else Max > J);
      R : Boolean := (for some J in 2 .. One => Max > J + 1);

      subtype Upto is Integer range 1 .. (if Is_Nul then 5 else Max + 1);
      subtype Low is Integer
        with Dynamic_Predicate => Max = null or else Low <= Max + 1;

      type Rec is record
         X : Integer := (if Max = null then 106 else Max + 1);
      end record;

      Z : Rec;

      function Next return Integer
      is (if Max = null then 107 else Max - 1);

      procedure Def
        (X : Low     := (if Max = null then 108 else Max + 1);
         Y : Boolean := Max /= null and then Max > 3)
      with Pre  => Max = null or else X < Max + 1,
           Post => (if Max /= null then X < Max + 1);

      procedure Def
        (X : Low     := (if Max = null then 108 else Max + 1);
         Y : Boolean := Max /= null and then Max > 3) is
      begin
         Put_Line (X'Image & Y'Image);
      end Def;

      generic
         Lim : W;
      function Gen return Integer;

      function Gen return Integer is
      begin
         if Lim /= null then
            return Integer (Lim + 1);
         end if;

         return 109;
      end Gen;

      --  The statement is not static in the template, and there is no error
      --  in the instance

      function Inst is new Gen (null);

   begin
      Put_Line (A'Image & B'Image & C'Image & D'Image & E'Image & F'Image);
      Put_Line (Integer (G)'Image & H (2)'Image & Upto'Last'Image);
      Put_Line (L'Image & M'Image & O'Image & P'Image & Q'Image & R'Image);
      Put_Line (Z.X'Image & Next'Image & Inst'Image & S'Image);
      Def;

      if Max /= null and then Max > 3 then
         Put_Line ("if");
      elsif Max = null or else Max + 1 > 2 then
         Put_Line ("elsif");
      end if;

      while Max /= null and then Max > One loop
         One := One + 1;
      end loop;

      --  Without a guard, the check is made when the operand is evaluated

      begin
         One := (if One = 1 then Max + 1 else 2);
         Put_Line ("not raised");
      exception
         when Constraint_Error => Put_Line ("null constant");
      end;
   end Static_Null;

   N : null or Integer;
   I : Natural := 0;

begin
   Static_Null;

   for J in V'Range loop
      Put (Larger (V (J), 5)'Image & Larger (5, V (J))'Image);
   end loop;

   Put_Line (Sum (V)'Image);
   N := Next (V (1));
   Put (Integer'Image (Integer (N)));
   N := Next (V (2));
   Put_Line (Boolean'Image (N = null) & Strict (10)'Image);

   Def (5);
   Def (null);

   while I < 4 and then (V (I + 1) = null or else V (I + 1) < 8) loop
      I := I + 1;
   end loop;

   Put_Line (I'Image);

   Put_Line (Boolean'Image (for some E of V => E /= null and then E = 8)
             & Boolean'Image (for all E of V => E = null or else E > 3));

   begin
      Put_Line (Strict (null)'Image);
   exception
      when Constraint_Error => Put_Line ("null precondition");
   end;

   begin
      if V (2) > 3 or else True then
         Put_Line ("not raised");
      end if;
   exception
      when Constraint_Error => Put_Line ("null condition");
   end;
end Opt_Predef_Ops_Guard;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  100 101 102 103 104 105
--  OUTPUT:  1 2 5
--  OUTPUT: FALSETRUETRUETRUETRUEFALSE
--  OUTPUT:  106 107 109 110
--  OUTPUT:  108FALSE
--  OUTPUT: elsif
--  OUTPUT: null constant
--  OUTPUT: FALSETRUEFALSETRUETRUEFALSEFALSETRUE 11
--  OUTPUT:  4TRUE 4
--  OUTPUT: bounds 5
--  OUTPUT: predicate
--  OUTPUT: null
--  OUTPUT:  2
--  OUTPUT: TRUEFALSE
--  OUTPUT: null precondition
--  OUTPUT: null condition
