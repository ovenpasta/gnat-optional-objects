--  Names of operators in generic associations, defaults, renamings,
--  overriding indicators and 'Reduce, in units with user-defined operators
--  whose profile includes null. Those that do not hide the predefined
--  operator, or are not the actual, change nothing.

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_op_names_g.ads support/opt_op_names_g.adb support/opt_op_names_p.ads support/opt_op_names_p.adb
--  VALGRIND
--  OUTPUT: done
--  TEST: run -gnatX0 -O2 -gnatn -gnata
--  WITH: support/opt_op_names_g.ads support/opt_op_names_g.adb support/opt_op_names_p.ads support/opt_op_names_p.adb
--  VALGRIND
--  OUTPUT: done

with Ada.Containers.Ordered_Sets;
with Ada.Containers.Vectors;
with Ada.Text_IO; use Ada.Text_IO;
with Opt_Op_Names_G;
with Opt_Op_Names_P;
procedure Opt_Op_Names is
   package P renames Opt_Op_Names_P;

   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;

   use P;

   --  The operators of K are private in P, so not visible here

   package I_K is new Opt_Op_Names_G (K);
   package I_L is new Opt_Op_Names_G (L, Plus, Less);
   package Inner_L is new I_L.Inner (Plus);

   package Sets is new Ada.Containers.Ordered_Sets (L, Less);
   package Vectors is new Ada.Containers.Vectors (Positive, L);
   package Sorting is new Vectors.Generic_Sorting (Less);

   --  Renamings of the user-defined operators, and of predefined ones

   function Add (A, B : null or L) return null or L renames "+";
   function Add_2 (A, B : null or L) return null or L renames P."+";
   function Neg (A : null or L) return null or L renames "-";
   function Sub (A, B : L) return L renames "-";
   function Add_K (A, B : K) return K renames "+";

   type N is range 0 .. 100;
   function Early (A, B : N) return N renames "+";

   --  The default is the operator visible here, not at the instantiation

   generic
      with function F (A, B : N) return N is "+";
   function Default (X : N) return N;
   function Default (X : N) return N is (F (X, 1));

   function "+" (A, B : null or N) return null or N is (53);
   function Late (A, B : null or N) return null or N renames "+";

   function I_Default is new Default;

   type A is array (1 .. 3) of L;
   function "&" (X : L; Y : null or L) return L is (X - L (Y));

   --  An equality whose result is not of type Boolean does not hide the
   --  predefined one.

   type MB is new Boolean;
   function "=" (A, B : N) return null or MB is (True);

   --  Exponentiation

   type E is range 0 .. 100;
   function "**" (X : null or E; Y : null or Integer) return null or E is
     (if Y = null then 80 else 81);

   VK : constant K := 2;
   VL : constant L := 2;
   OL : constant null or L := 2;
   VE : constant E := 2;
   OI : null or Integer := 2;
   Red : L;
   Set : Sets.Set;
   Vec : Vectors.Vector;
begin
   Check ("before", Before.Sum (2, 3) = 5 and then Before.Nested_Sum (2, 3) = 5
     and then not Before.Less (3, 2));
   Check ("not visible", I_K.Sum (VK, 3) = 5 and then I_K.Nested_Sum (2, 3) = 5
     and then not I_K.Less (3, 2));
   Check ("explicit actual", I_L.Sum (VL, 3) = 60
     and then I_L.Nested_Sum (2, 3) = 60 and then I_L.Less (3, 2)
     and then Inner_L.Sum (2, 3) = 60);

   Check ("renaming", L'(Add (VL, 1)) = 50 and then L'(Add_2 (OL, VL)) = 50
     and then L'(Neg (OL)) = 52);
   Check ("predefined", Sub (3, VL) = 1 and then Add_K (VK, 3) = 5);
   Check ("before and after", Early (2, 3) = 5 and then N'(Late (2, 3)) = 53);

   Check ("default name", Early (I_Default (2), 0) = 3);

   for X in L range 1 .. 3 loop
      Set.Insert (X);
      Vec.Append (X);
   end loop;

   Sorting.Sort (Vec);
   Check ("set", Set.First_Element = 3 and then Set.Last_Element = 1);
   Check ("vector", Vec.First_Element = 3 and then Sorting.Is_Sorted (Vec));

   Check ("equality", not Boolean'(Early (2, 3) = 4)
     and then Boolean (MB'(Early (2, 3) = 4)));

   --  A reducer needs the same subtype for its first formal and its result

   Red := A'(30, 1, 2)'Reduce ("&", 90);
   Check ("reduce", Red = 57);

   Check ("infix **", E'(VE ** 2) = 81 and then E'(VE ** OI) = 81
     and then E'("**" (VE, OI)) = 81);
   OI := null;
   Check ("null exponent", E'(VE ** OI) = 80 and then E'(VE ** null) = 80);
   Put_Line ("done");
end Opt_Op_Names;
