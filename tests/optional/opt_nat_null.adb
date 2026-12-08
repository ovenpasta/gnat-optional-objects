--  Steps 2.2 and 2.3: null semantics of optional objects (default null,
--  "=" and "/=" with null, Constraint_Error on the use of the value of a
--  null object), deep equality (also composed into enclosing records and
--  arrays, and using a user-defined "=" of the designated record type), and
--  prefixes of optional arrays (indexing, slices, array attributes)

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Nat_Null is
   procedure Check (Cond : Boolean; Msg : String);

   procedure Check (Cond : Boolean; Msg : String) is
   begin
      Put_Line ((if Cond then "ok   " else "FAIL ") & Msg);
   end Check;

   package P is
      type Key is record
         K     : Integer;
         Noise : Integer;
      end record;
      overriding function "=" (L, R : Key) return Boolean is (L.K = R.K);
      --  Only K is significant

      type Vec is array (Positive range <>) of Integer;

      type Tree is record
         Data        : Integer;
         Left, Right : null or Tree;
      end record;

      type Holder is record
         A : null or Key;
         V : null or Vec;
         N : Natural := 0;
      end record;

      type Keys is array (1 .. 2) of null or Key;
   end P;
   use P;

   procedure Take (X : Tree) is null;
   function Value (V : Integer) return Integer is (V);

   X, Y   : null or Key;
   V1, V2 : null or Vec;
   T      : null or Tree;
   H1, H2 : Holder;
   K1, K2 : Keys;
   I      : Integer := 0;
begin
   --  Defaults

   Check (X = null and then null = X and then not (X /= null), "default");
   Check (H1.A = null and then H1.V = null and then K1 (2) = null,
          "default of components");
   Check (X = Y and then H1 = H2 and then K1 = K2, "null equals null");

   --  Comparison of a null and a non-null object

   X := (K => 1, Noise => 1);
   Check (X /= null and then null /= X and then X /= Y and then Y /= X,
          "null and non-null are not equal");

   --  The user-defined "=" of Key is used, also when composed

   Y := (K => 1, Noise => 2);
   Check (X = Y, "user-defined equality of the designated type");
   Y.K := 2;
   Check (X /= Y, "user-defined equality, not equal");
   H1.A := (K => 5, Noise => 0);
   H2.A := (K => 5, Noise => 9);
   K1 (1) := H1.A;
   K2 (1) := H2.A;
   Check (H1 = H2 and then K1 = K2, "equality composes into records, arrays");
   H2.V := [1, 2, 3];
   Check (H1 /= H2, "record with a null and a non-null component");
   H1.V := [1, 2, 3];
   Check (H1 = H2, "record with equal optional arrays");
   K2 (2) := X;
   Check (K1 /= K2, "array with a null and a non-null component");

   --  Optional arrays

   V1 := [10, 20, 30];
   V2 := V1;
   Check (V1 = V2 and then V1'First = 1 and then V1'Last = 3
            and then V1'Length = 3, "array attributes");
   for J in V1'Range loop
      I := I + V1 (J);
   end loop;
   Check (I = 60, "indexing as a value");
   V2 (2) := 0;
   V2 (1 .. 1) := [5];
   Check (V2 (1) = 5 and then V2 (2) = 0 and then V1 (2) = 20,
          "indexing and slice as names, copy is deep");
   Check (V1 (2 .. 3) = [20, 30] and then V1 /= V2, "slice as a value");

   --  Chains of prefixes

   T := (Data => 1, others => <>);
   T.Left := (Data => 2, Left => <>, Right => (Data => 3, others => <>));
   Check (T.Left.Right.Data = 3, "chain of prefixes");
   T.Left.Right.Data := 4;
   Check (T.Left.Right.Data = 4, "chain of prefixes as a name");

   --  Constraint_Error when the value of a null object is used

   V1 := null;

   begin
      I := V1 (1);
      Check (False, "indexing null");
   exception
      when Constraint_Error => Check (True, "indexing null");
   end;

   begin
      I := V1'Length;
      Check (False, "attribute of null");
   exception
      when Constraint_Error => Check (True, "attribute of null");
   end;

   begin
      V1 (1 .. 2) := [1, 2];
      Check (False, "slice of null");
   exception
      when Constraint_Error => Check (True, "slice of null");
   end;

   begin
      I := Value (T.Right.Data);
      Check (False, "selection from null");
   exception
      when Constraint_Error => Check (True, "selection from null");
   end;

   begin
      T.Left.Left.Data := 0;
      Check (False, "assignment through null");
   exception
      when Constraint_Error => Check (True, "assignment through null");
   end;

   begin
      Take (T.Right);
      Check (False, "null as a value of the designated type");
   exception
      when Constraint_Error =>
         Check (True, "null as a value of the designated type");
   end;

   begin
      declare
         Z : constant Tree := T.Left.Left;
      begin
         Check (Z.Data = 0, "initialization with null");
      end;
   exception
      when Constraint_Error => Check (True, "initialization with null");
   end;

   Check (T.Left.Right.Data = 4 and then T.Right = null, "unchanged");
end Opt_Nat_Null;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: ok   default
--  OUTPUT: ok   default of components
--  OUTPUT: ok   null equals null
--  OUTPUT: ok   null and non-null are not equal
--  OUTPUT: ok   user-defined equality of the designated type
--  OUTPUT: ok   user-defined equality, not equal
--  OUTPUT: ok   equality composes into records, arrays
--  OUTPUT: ok   record with a null and a non-null component
--  OUTPUT: ok   record with equal optional arrays
--  OUTPUT: ok   array with a null and a non-null component
--  OUTPUT: ok   array attributes
--  OUTPUT: ok   indexing as a value
--  OUTPUT: ok   indexing and slice as names, copy is deep
--  OUTPUT: ok   slice as a value
--  OUTPUT: ok   chain of prefixes
--  OUTPUT: ok   chain of prefixes as a name
--  OUTPUT: ok   indexing null
--  OUTPUT: ok   attribute of null
--  OUTPUT: ok   slice of null
--  OUTPUT: ok   selection from null
--  OUTPUT: ok   assignment through null
--  OUTPUT: ok   null as a value of the designated type
--  OUTPUT: ok   initialization with null
--  OUTPUT: ok   unchanged

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: ok   default
--  OUTPUT: ok   default of components
--  OUTPUT: ok   null equals null
--  OUTPUT: ok   null and non-null are not equal
--  OUTPUT: ok   user-defined equality of the designated type
--  OUTPUT: ok   user-defined equality, not equal
--  OUTPUT: ok   equality composes into records, arrays
--  OUTPUT: ok   record with a null and a non-null component
--  OUTPUT: ok   record with equal optional arrays
--  OUTPUT: ok   array with a null and a non-null component
--  OUTPUT: ok   array attributes
--  OUTPUT: ok   indexing as a value
--  OUTPUT: ok   indexing and slice as names, copy is deep
--  OUTPUT: ok   slice as a value
--  OUTPUT: ok   chain of prefixes
--  OUTPUT: ok   chain of prefixes as a name
--  OUTPUT: ok   indexing null
--  OUTPUT: ok   attribute of null
--  OUTPUT: ok   slice of null
--  OUTPUT: ok   selection from null
--  OUTPUT: ok   assignment through null
--  OUTPUT: ok   null as a value of the designated type
--  OUTPUT: ok   initialization with null
--  OUTPUT: ok   unchanged

--  TEST: run -gnatX0 -gnata -gnatVa
--  VALGRIND
--  OUTPUT: ok   default
--  OUTPUT: ok   default of components
--  OUTPUT: ok   null equals null
--  OUTPUT: ok   null and non-null are not equal
--  OUTPUT: ok   user-defined equality of the designated type
--  OUTPUT: ok   user-defined equality, not equal
--  OUTPUT: ok   equality composes into records, arrays
--  OUTPUT: ok   record with a null and a non-null component
--  OUTPUT: ok   record with equal optional arrays
--  OUTPUT: ok   array with a null and a non-null component
--  OUTPUT: ok   array attributes
--  OUTPUT: ok   indexing as a value
--  OUTPUT: ok   indexing and slice as names, copy is deep
--  OUTPUT: ok   slice as a value
--  OUTPUT: ok   chain of prefixes
--  OUTPUT: ok   chain of prefixes as a name
--  OUTPUT: ok   indexing null
--  OUTPUT: ok   attribute of null
--  OUTPUT: ok   slice of null
--  OUTPUT: ok   selection from null
--  OUTPUT: ok   assignment through null
--  OUTPUT: ok   null as a value of the designated type
--  OUTPUT: ok   initialization with null
--  OUTPUT: ok   unchanged

--  TEST: run -gnatX0 -gnatwa -gnatwe -gnaty
--  VALGRIND
--  OUTPUT: ok   default
--  OUTPUT: ok   default of components
--  OUTPUT: ok   null equals null
--  OUTPUT: ok   null and non-null are not equal
--  OUTPUT: ok   user-defined equality of the designated type
--  OUTPUT: ok   user-defined equality, not equal
--  OUTPUT: ok   equality composes into records, arrays
--  OUTPUT: ok   record with a null and a non-null component
--  OUTPUT: ok   record with equal optional arrays
--  OUTPUT: ok   array with a null and a non-null component
--  OUTPUT: ok   array attributes
--  OUTPUT: ok   indexing as a value
--  OUTPUT: ok   indexing and slice as names, copy is deep
--  OUTPUT: ok   slice as a value
--  OUTPUT: ok   chain of prefixes
--  OUTPUT: ok   chain of prefixes as a name
--  OUTPUT: ok   indexing null
--  OUTPUT: ok   attribute of null
--  OUTPUT: ok   slice of null
--  OUTPUT: ok   selection from null
--  OUTPUT: ok   assignment through null
--  OUTPUT: ok   null as a value of the designated type
--  OUTPUT: ok   initialization with null
--  OUTPUT: ok   unchanged
