--  Review 8 corpus program (tools/review8/c/src/e36_nested.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Deeply nested data: a school is a record holding an array of classes,
--  each class holds an array of students and an optional teacher record,
--  each student holds an optional grade list and an optional guardian
--  record (itself holding an optional address). Exercises slices of arrays
--  of records with optional parts, aggregate assignment with others,
--  whole-array assignment, sliding assignment of overlapping slices,
--  component-wise copies, nested loops over parts, and "=" on the nests.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E36_Nested is

   type Grade is record
      Subject : Character;
      Score   : Natural;
      Next    : null or Grade;
   end record;
   subtype Grades is null or Grade;

   type Address is record
      Street : String (1 .. 5);
      No     : Positive;
   end record;

   type Guardian is record
      Initial : Character;
      Home    : null or Address;
   end record;

   type Student is record
      Id     : Natural := 0;
      Marks  : Grades;
      Parent : null or Guardian;
   end record;

   type Student_Array is array (Positive range <>) of Student;

   type Teacher is record
      Initial : Character;
      Years   : Natural;
   end record;

   type Class is record
      Name     : Character := '?';
      Size     : Natural := 0;
      Pupils   : Student_Array (1 .. 6);
      Lead     : null or Teacher;
   end record;

   type Class_Array is array (1 .. 4) of Class;

   type School is record
      Classes : Class_Array;
      Archive : null or Class;
   end record;

   function Grade_Sum (G : Grades) return Natural is
     (if G = null then 0 else G.Score + Grade_Sum (G.Next));

   function Grade_Count (G : Grades) return Natural is
     (if G = null then 0 else 1 + Grade_Count (G.Next));

   procedure Add_Grade (S : in out Student; Subj : Character; Score : Natural)
   is
   begin
      S.Marks := Grade'(Subject => Subj, Score => Score, Next => S.Marks);
   end Add_Grade;

   procedure Enroll (C : in out Class; Id : Positive; With_Parent : Boolean) is
   begin
      C.Size := C.Size + 1;
      C.Pupils (C.Size) :=
        (Id     => Id,
         Marks  => null,
         Parent => (if With_Parent
                    then Guardian'(Initial => Character'Val (64 + Id mod 26),
                                   Home => (if Id mod 2 = 0
                                            then Address'("Elm  ", Id)
                                            else null))
                    else null));
   end Enroll;

   procedure Curve (Marks : in out Grades; Bonus : Natural) is
   begin
      if Marks /= null then
         Marks.Score := Natural'Min (100, Marks.Score + Bonus);
         Curve (Marks.Next, Bonus);
      end if;
   end Curve;

   function Class_Total (C : Class) return Natural is
      T : Natural := 0;
   begin
      for P of C.Pupils (1 .. C.Size) loop
         T := T + Grade_Sum (P.Marks);
      end loop;
      return T;
   end Class_Total;

   procedure Report (S : School; Title : String) is
   begin
      Put_Line (Title & ":");
      for C of S.Classes loop
         Put ("  class " & C.Name & " size" & C.Size'Image & " total" &
              Class_Total (C)'Image);
         if C.Lead /= null then
            Put (" lead " & C.Lead.Initial & C.Lead.Years'Image);
         end if;
         Put (" |");
         for P of C.Pupils (1 .. C.Size) loop
            Put (P.Id'Image & "/" & Grade_Count (P.Marks)'Image);
            if P.Parent /= null then
               Put ("p" & P.Parent.Initial);
               if P.Parent.Home /= null then
                  Put ("@" & P.Parent.Home.No'Image);
               end if;
            end if;
         end loop;
         New_Line;
      end loop;
      if S.Archive /= null then
         Put_Line ("  archive " & S.Archive.Name & " size" &
                   S.Archive.Size'Image & " total" &
                   Class_Total (S.Archive)'Image);
      end if;
   end Report;

   S, T : School;
begin
   for I in S.Classes'Range loop
      S.Classes (I).Name := Character'Val (Character'Pos ('A') + I - 1);
      for J in 1 .. I + 1 loop
         Enroll (S.Classes (I), I * 10 + J, (I + J) mod 3 /= 0);
         for K in 1 .. J loop
            Add_Grade (S.Classes (I).Pupils (S.Classes (I).Size),
                       Character'Val (Character'Pos ('m') + K),
                       50 + 7 * K + J);
         end loop;
      end loop;
      if I mod 2 = 1 then
         S.Classes (I).Lead := Teacher'(Initial => 'T', Years => I * 3);
      end if;
   end loop;
   Report (S, "initial");

   --  curve everyone in class C, through nested parts
   for P of S.Classes (3).Pupils (1 .. S.Classes (3).Size) loop
      Curve (P.Marks, 10);
   end loop;
   Curve (S.Classes (1).Pupils (2).Marks, 40);

   --  copy, then shift pupils of class D left by one (overlapping slice)
   T := S;
   S.Classes (4).Pupils (1 .. 4) := S.Classes (4).Pupils (2 .. 5);
   S.Classes (4).Pupils (5) := (others => <>);
   S.Classes (4).Size := 4;
   --  and right by one in class B
   S.Classes (2).Pupils (2 .. 4) := S.Classes (2).Pupils (1 .. 3);
   S.Classes (2).Pupils (1) := (Id => 99, Marks => Grade'('z', 1, null),
                                Parent => null);
   S.Classes (2).Size := 4;
   Report (S, "after edits");
   Put_Line ("copy unchanged: total D" & Class_Total (T.Classes (4))'Image &
             " size" & T.Classes (4).Size'Image);

   --  archive class A, replace it by an aggregate
   S.Archive := S.Classes (1);
   S.Classes (1) := (Name => 'N', Size => 0, Pupils => (others => <>),
                     Lead => Teacher'('N', 0));
   Enroll (S.Classes (1), 1, True);
   --  swap classes 2 and 3 via a temporary
   declare
      Tmp : constant Class := S.Classes (2);
   begin
      S.Classes (2) := S.Classes (3);
      S.Classes (3) := Tmp;
   end;
   --  a guardian moves house
   for C of S.Classes loop
      for P of C.Pupils loop
         if P.Parent /= null and then P.Parent.Home /= null then
            P.Parent.Home.No := P.Parent.Home.No + 1000;
         elsif P.Parent /= null then
            P.Parent.Home := Address'("Oak  ", 1);
         end if;
      end loop;
   end loop;
   Report (S, "archived/swapped/moved");

   --  whole-array assignment and comparison
   T.Classes := S.Classes;
   Put_Line ("classes equal: " & Boolean'Image (T.Classes = S.Classes) &
             " schools equal: " & Boolean'Image (T = S));
   T.Archive := S.Archive;
   Put_Line ("schools equal: " & Boolean'Image (T = S));
   T.Classes (4).Pupils (1).Marks.Next := null;
   Put_Line ("schools equal: " & Boolean'Image (T = S));
   S := (Classes => (others => (Name => '-', Size => 0,
                                Pupils => (others => <>), Lead => null)),
         Archive => null);
   Report (S, "cleared");
   Report (T, "kept");
end Opt_Corpus3_E36_Nested;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: initial:
--  OUTPUT:   class A size 2 total 183 lead T 3 | 11/ 1pK 12/ 2
--  OUTPUT:   class B size 3 total 384 | 21/ 1 22/ 2pV@ 22 23/ 3pW
--  OUTPUT:   class C size 4 total 670 lead T 9 | 31/ 1pE 32/ 2pF@ 32 33/ 3 34/ 4pH@ 34
--  OUTPUT:   class D size 5 total 1050 | 41/ 1pO 42/ 2 43/ 3pQ 44/ 4pR@ 44 45/ 5
--  OUTPUT: after edits:
--  OUTPUT:   class A size 2 total 257 lead T 3 | 11/ 1pK 12/ 2
--  OUTPUT:   class B size 4 total 385 | 99/ 1 21/ 1 22/ 2pV@ 22 23/ 3pW
--  OUTPUT:   class C size 4 total 770 lead T 9 | 31/ 1pE 32/ 2pF@ 32 33/ 3 34/ 4pH@ 34
--  OUTPUT:   class D size 4 total 992 | 42/ 2 43/ 3pQ 44/ 4pR@ 44 45/ 5
--  OUTPUT: copy unchanged: total D 1050 size 5
--  OUTPUT: archived/swapped/moved:
--  OUTPUT:   class N size 1 total 0 lead N 0 | 1/ 0pA@ 1
--  OUTPUT:   class C size 4 total 770 lead T 9 | 31/ 1pE@ 1 32/ 2pF@ 1032 33/ 3 34/ 4pH@ 1034
--  OUTPUT:   class B size 4 total 385 | 99/ 1 21/ 1 22/ 2pV@ 1022 23/ 3pW@ 1
--  OUTPUT:   class D size 4 total 992 | 42/ 2 43/ 3pQ@ 1 44/ 4pR@ 1044 45/ 5
--  OUTPUT:   archive A size 2 total 257
--  OUTPUT: classes equal: TRUE schools equal: FALSE
--  OUTPUT: schools equal: TRUE
--  OUTPUT: schools equal: FALSE
--  OUTPUT: cleared:
--  OUTPUT:   class - size 0 total 0 |
--  OUTPUT:   class - size 0 total 0 |
--  OUTPUT:   class - size 0 total 0 |
--  OUTPUT:   class - size 0 total 0 |
--  OUTPUT: kept:
--  OUTPUT:   class N size 1 total 0 lead N 0 | 1/ 0pA@ 1
--  OUTPUT:   class C size 4 total 770 lead T 9 | 31/ 1pE@ 1 32/ 2pF@ 1032 33/ 3 34/ 4pH@ 1034
--  OUTPUT:   class B size 4 total 385 | 99/ 1 21/ 1 22/ 2pV@ 1022 23/ 3pW@ 1
--  OUTPUT:   class D size 4 total 933 | 42/ 1 43/ 3pQ@ 1 44/ 4pR@ 1044 45/ 5
--  OUTPUT:   archive A size 2 total 257

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: initial:
--  OUTPUT:   class A size 2 total 183 lead T 3 | 11/ 1pK 12/ 2
--  OUTPUT:   class B size 3 total 384 | 21/ 1 22/ 2pV@ 22 23/ 3pW
--  OUTPUT:   class C size 4 total 670 lead T 9 | 31/ 1pE 32/ 2pF@ 32 33/ 3 34/ 4pH@ 34
--  OUTPUT:   class D size 5 total 1050 | 41/ 1pO 42/ 2 43/ 3pQ 44/ 4pR@ 44 45/ 5
--  OUTPUT: after edits:
--  OUTPUT:   class A size 2 total 257 lead T 3 | 11/ 1pK 12/ 2
--  OUTPUT:   class B size 4 total 385 | 99/ 1 21/ 1 22/ 2pV@ 22 23/ 3pW
--  OUTPUT:   class C size 4 total 770 lead T 9 | 31/ 1pE 32/ 2pF@ 32 33/ 3 34/ 4pH@ 34
--  OUTPUT:   class D size 4 total 992 | 42/ 2 43/ 3pQ 44/ 4pR@ 44 45/ 5
--  OUTPUT: copy unchanged: total D 1050 size 5
--  OUTPUT: archived/swapped/moved:
--  OUTPUT:   class N size 1 total 0 lead N 0 | 1/ 0pA@ 1
--  OUTPUT:   class C size 4 total 770 lead T 9 | 31/ 1pE@ 1 32/ 2pF@ 1032 33/ 3 34/ 4pH@ 1034
--  OUTPUT:   class B size 4 total 385 | 99/ 1 21/ 1 22/ 2pV@ 1022 23/ 3pW@ 1
--  OUTPUT:   class D size 4 total 992 | 42/ 2 43/ 3pQ@ 1 44/ 4pR@ 1044 45/ 5
--  OUTPUT:   archive A size 2 total 257
--  OUTPUT: classes equal: TRUE schools equal: FALSE
--  OUTPUT: schools equal: TRUE
--  OUTPUT: schools equal: FALSE
--  OUTPUT: cleared:
--  OUTPUT:   class - size 0 total 0 |
--  OUTPUT:   class - size 0 total 0 |
--  OUTPUT:   class - size 0 total 0 |
--  OUTPUT:   class - size 0 total 0 |
--  OUTPUT: kept:
--  OUTPUT:   class N size 1 total 0 lead N 0 | 1/ 0pA@ 1
--  OUTPUT:   class C size 4 total 770 lead T 9 | 31/ 1pE@ 1 32/ 2pF@ 1032 33/ 3 34/ 4pH@ 1034
--  OUTPUT:   class B size 4 total 385 | 99/ 1 21/ 1 22/ 2pV@ 1022 23/ 3pW@ 1
--  OUTPUT:   class D size 4 total 933 | 42/ 1 43/ 3pQ@ 1 44/ 4pR@ 1044 45/ 5
--  OUTPUT:   archive A size 2 total 257
