--  Non-interference corpus (review6/corpus/src/c10_containers.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Standard containers of records that contain optionals: a vector of
--  employees with optional address records and optional history lists,
--  a hashed map from ids to such records. Update_Element / Reference /
--  iteration with in place modification of the optional parts, deletion
--  and reinsertion, cursors, Insert, Swap, Reverse_Elements.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Containers.Vectors;
with Ada.Containers.Hashed_Maps;

procedure Opt_Corpus_C10_Containers is

   type Addr is record
      Street : String (1 .. 6);
      Zip    : Natural;
   end record;

   type Change is record
      Amount : Integer;
      Next   : null or Change;
   end record;

   type Employee is record
      Id      : Natural;
      Salary  : Integer;
      Home    : null or Addr;
      History : null or Change;
   end record;

   package Emp_Vectors is new Ada.Containers.Vectors (Positive, Employee);
   use Emp_Vectors;

   function Hash (K : Natural) return Ada.Containers.Hash_Type is
     (Ada.Containers.Hash_Type (K mod 97));

   package Emp_Maps is new Ada.Containers.Hashed_Maps
     (Key_Type => Natural, Element_Type => Employee, Hash => Hash,
      Equivalent_Keys => "=");

   procedure Raise_Salary (E : in out Employee; By : Integer) is
   begin
      E.Salary := E.Salary + By;
      E.History := Change'(Amount => By, Next => E.History);
   end Raise_Salary;

   procedure Bonus (E : in out Employee) is
   begin
      Raise_Salary (E, 500);
   end Bonus;

   procedure Move (E : in out Employee) is
   begin
      if E.Home = null then
         E.Home := Addr'("avenue", 99);
      else
         E.Home.Zip := E.Home.Zip + 1000;
      end if;
   end Move;

   procedure Undo_Last (E : in out Employee) is
   begin
      if E.History /= null then
         E.Salary := E.Salary - E.History.Amount;
         E.History := E.History.Next;
      end if;
   end Undo_Last;

   procedure Bonus_KV (K : Natural; E : in out Employee) is
   begin
      Bonus (E);
   end Bonus_KV;

   procedure Move_KV (K : Natural; E : in out Employee) is
   begin
      Move (E);
   end Move_KV;

   function History_Sum (C : null or Change) return Integer is
     (if C = null then 0 else C.Amount + History_Sum (C.Next));

   function Show (E : Employee) return String is
     (E.Id'Image & ":" & E.Salary'Image
      & (if E.Home = null then " -" else " " & E.Home.Street & E.Home.Zip'Image)
      & " h" & History_Sum (E.History)'Image);

   V, W : Vector;
   M    : Emp_Maps.Map;
   C    : Emp_Maps.Cursor;
begin
   for I in 1 .. 5 loop
      V.Append (Employee'(Id => I, Salary => 1000 * I,
                          Home => (if I mod 2 = 0 then Addr'("street", I)
                                   else null),
                          History => null));
   end loop;

   for E of V loop
      Raise_Salary (E, 10);
   end loop;
   V.Update_Element (3, Bonus'Access);
   V.Update_Element (3, Move'Access);
   V.Update_Element (2, Move'Access);
   Raise_Salary (V.Reference (5), 7);
   Raise_Salary (V (4), 3);
   Undo_Last (V (4));
   for E of V loop
      Put_Line (Show (E));
   end loop;

   W := V;
   V.Swap (1, 5);
   V.Reverse_Elements;
   V.Delete (2);
   V.Insert (1, W (2));
   Undo_Last (V (1));
   Put_Line ("w(1): " & Show (W (1)));
   for E of V loop
      Put (E.Id'Image);
   end loop;
   New_Line;

   for E of V loop
      M.Include (E.Id, E);
   end loop;
   M.Update_Element (M.Find (3), Bonus_KV'Access);
   M (2).History := null;
   M.Reference (1).Home := M (2).Home;
   C := M.First;
   while Emp_Maps.Has_Element (C) loop
      if Emp_Maps.Element (C).Salary > 4000 then
         M.Update_Element (C, Move_KV'Access);
      end if;
      Emp_Maps.Next (C);
   end loop;
   M.Exclude (4);
   M.Delete (5);
   M.Insert (5, V (5));
   M.Include (4, Employee'(4, 1, null, Change'(1, Change'(2, null))));
   for K in 1 .. 5 loop
      Put_Line ("map " & Show (M (K)));
   end loop;
   M.Clear;
   V.Clear;
   Put_Line ("w length" & W.Length'Image & " last " & Show (W.Last_Element));
end Opt_Corpus_C10_Containers;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1: 1010 - h 10
--  OUTPUT:  2: 2010 street 1002 h 10
--  OUTPUT:  3: 3510 avenue 99 h 510
--  OUTPUT:  4: 4010 street 4 h 10
--  OUTPUT:  5: 5017 - h 17
--  OUTPUT: w(1):  1: 1010 - h 10
--  OUTPUT:  2 1 3 2 5
--  OUTPUT: map  1: 1010 street 1002 h 10
--  OUTPUT: map  2: 2010 street 1002 h 0
--  OUTPUT: map  3: 4010 avenue 1099 h 1010
--  OUTPUT: map  4: 1 - h 3
--  OUTPUT: map  5: 5017 - h 17
--  OUTPUT: w length 5 last  5: 5017 - h 17

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1: 1010 - h 10
--  OUTPUT:  2: 2010 street 1002 h 10
--  OUTPUT:  3: 3510 avenue 99 h 510
--  OUTPUT:  4: 4010 street 4 h 10
--  OUTPUT:  5: 5017 - h 17
--  OUTPUT: w(1):  1: 1010 - h 10
--  OUTPUT:  2 1 3 2 5
--  OUTPUT: map  1: 1010 street 1002 h 10
--  OUTPUT: map  2: 2010 street 1002 h 0
--  OUTPUT: map  3: 4010 avenue 1099 h 1010
--  OUTPUT: map  4: 1 - h 3
--  OUTPUT: map  5: 5017 - h 17
--  OUTPUT: w length 5 last  5: 5017 - h 17

--  TEST: run -gnatX0 -gnatp
--  OUTPUT:  1: 1010 - h 10
--  OUTPUT:  2: 2010 street 1002 h 10
--  OUTPUT:  3: 3510 avenue 99 h 510
--  OUTPUT:  4: 4010 street 4 h 10
--  OUTPUT:  5: 5017 - h 17
--  OUTPUT: w(1):  1: 1010 - h 10
--  OUTPUT:  2 1 3 2 5
--  OUTPUT: map  1: 1010 street 1002 h 10
--  OUTPUT: map  2: 2010 street 1002 h 0
--  OUTPUT: map  3: 4010 avenue 1099 h 1010
--  OUTPUT: map  4: 1 - h 3
--  OUTPUT: map  5: 5017 - h 17
--  OUTPUT: w length 5 last  5: 5017 - h 17

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT:  1: 1010 - h 10
--  OUTPUT:  2: 2010 street 1002 h 10
--  OUTPUT:  3: 3510 avenue 99 h 510
--  OUTPUT:  4: 4010 street 4 h 10
--  OUTPUT:  5: 5017 - h 17
--  OUTPUT: w(1):  1: 1010 - h 10
--  OUTPUT:  2 1 3 2 5
--  OUTPUT: map  1: 1010 street 1002 h 10
--  OUTPUT: map  2: 2010 street 1002 h 0
--  OUTPUT: map  3: 4010 avenue 1099 h 1010
--  OUTPUT: map  4: 1 - h 3
--  OUTPUT: map  5: 5017 - h 17
--  OUTPUT: w length 5 last  5: 5017 - h 17
