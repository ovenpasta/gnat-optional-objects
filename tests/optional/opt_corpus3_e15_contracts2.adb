--  Review 8 corpus program (tools/review8/c/src/e15_contracts2.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  SWITCHES: -gnata
--  Contracts on recursive tree operations with assertions enabled:
--  Post => Sorted (T) and Size (T) = Size (T'Old) + 1 on insert, 'Old of
--  whole optional trees and of parts, expression functions in contracts,
--  a Dynamic_Predicate subtype over an optional (non-null trees), records
--  with an optional part constrained by a predicate, and a postcondition
--  failure caught for a deliberately buggy operation.

with Ada.Text_IO; use Ada.Text_IO;
with Ada.Assertions; use Ada.Assertions;

procedure Opt_Corpus3_E15_Contracts2 is

   pragma Unsuppress (Predicate_Check);   --  the program relies on predicates

   type Node is record
      Key         : Integer;
      Left, Right : null or Node;
   end record;

   subtype Tree is null or Node;

   function Size (T : Tree) return Natural is
     (if T = null then 0 else 1 + Size (T.Left) + Size (T.Right));

   function All_Less (T : Tree; K : Integer) return Boolean is
     (T = null or else (T.Key < K and then All_Less (T.Left, K) and then All_Less (T.Right, K)));

   function All_Greater (T : Tree; K : Integer) return Boolean is
     (T = null or else (T.Key > K and then All_Greater (T.Left, K) and then All_Greater (T.Right, K)));

   function Sorted (T : Tree) return Boolean is
     (T = null or else
        (All_Less (T.Left, T.Key) and then All_Greater (T.Right, T.Key)
         and then Sorted (T.Left) and then Sorted (T.Right)));

   function Contains (T : Tree; K : Integer) return Boolean is
     (T /= null and then
        (T.Key = K or else (if K < T.Key then Contains (T.Left, K) else Contains (T.Right, K))));

   function Min (T : Tree) return Integer is
     (if T.Left = null then T.Key else Min (T.Left))
     with Pre => T /= null;

   function Height (T : Tree) return Natural is
     (if T = null then 0 else 1 + Natural'Max (Height (T.Left), Height (T.Right)));

   subtype Non_Empty is Tree with Dynamic_Predicate => Non_Empty /= null;

   procedure Insert (T : in out Tree; K : Integer)
     with Pre  => Sorted (T) and then not Contains (T, K),
          Post => Sorted (T) and then Contains (T, K) and then Size (T) = Size (T'Old) + 1;

   procedure Insert (T : in out Tree; K : Integer) is
   begin
      if T = null then
         T := Node'(Key => K, Left => null, Right => null);
      elsif K < T.Key then
         Insert (T.Left, K);
      else
         Insert (T.Right, K);
      end if;
   end Insert;

   procedure Delete (T : in out Tree; K : Integer)
     with Pre  => Sorted (T) and then Contains (T, K),
          Post => Sorted (T) and then not Contains (T, K) and then Size (T) = Size (T'Old) - 1;

   procedure Delete (T : in out Tree; K : Integer) is
   begin
      if K < T.Key then
         Delete (T.Left, K);
      elsif K > T.Key then
         Delete (T.Right, K);
      elsif T.Left = null then
         T := T.Right;
      elsif T.Right = null then
         T := T.Left;
      else
         declare
            M : constant Integer := Min (T.Right);
         begin
            Delete (T.Right, M);
            T.Key := M;
         end;
      end if;
   end Delete;

   procedure Mirror (T : in out Tree)
     with Post => Size (T) = Size (T'Old) and then Height (T) = Height (T'Old);

   procedure Mirror (T : in out Tree) is
      Tmp : Tree;
   begin
      if T /= null then
         Tmp := T.Left;
         T.Left := T.Right;
         T.Right := Tmp;
         Mirror (T.Left);
         Mirror (T.Right);
      end if;
   end Mirror;

   --  buggy: claims to keep the tree sorted but does not
   procedure Bump_Root (T : in out Non_Empty; By : Integer)
     with Post => Sorted (T) and then T.Key = T'Old.Key + By;

   procedure Bump_Root (T : in out Non_Empty; By : Integer) is
   begin
      T.Key := T.Key + By;
   end Bump_Root;

   function Sum (T : Tree) return Integer is
     (if T = null then 0 else T.Key + Sum (T.Left) + Sum (T.Right));

   function Root_Key (T : Non_Empty) return Integer is (T.Key);

   procedure Dump (T : Tree) is
   begin
      if T /= null then
         Put ("(");
         Dump (T.Left);
         Put (T.Key'Image);
         Dump (T.Right);
         Put (")");
      end if;
   end Dump;

   --  a record whose optional part must be a sorted tree

   type Index_Rec is record
      Name : String (1 .. 3);
      Keys : Tree;
   end record
     with Dynamic_Predicate => Sorted (Index_Rec.Keys);

   function Build (Name : String; From, To, Step : Integer) return Index_Rec
     with Post => Size (Build'Result.Keys) = (To - From) / Step + 1
   is
      T : Tree;
      K : Integer := From;
   begin
      while K <= To loop
         pragma Loop_Invariant (Sorted (T) and then Size (T) = (K - From) / Step);
         Insert (T, K);
         K := K + Step;
      end loop;
      return (Name => Name, Keys => T);
   end Build;

   T : Tree;
   Keys : constant array (1 .. 11) of Integer := (50, 20, 80, 10, 30, 70, 90, 25, 35, 75, 5);
begin
   for K of Keys loop
      Insert (T, K);
   end loop;
   Put ("tree: "); Dump (T); New_Line;
   Put_Line ("size" & Size (T)'Image & " height" & Height (T)'Image & " sum" & Sum (T)'Image);

   begin
      Insert (T, 30);
   exception
      when Assertion_Error => Put_Line ("duplicate insert refused");
   end;

   Delete (T, 20);
   Delete (T, 50);
   Delete (T, 5);
   Put ("after deletes: "); Dump (T); New_Line;
   begin
      Delete (T, 999);
   exception
      when Assertion_Error => Put_Line ("delete of missing key refused");
   end;

   declare
      Copy : Tree := T;
   begin
      Mirror (Copy);
      Put ("mirrored copy: "); Dump (Copy); New_Line;
      Put_Line ("copy sorted " & Sorted (Copy)'Image & ", original sorted " & Sorted (T)'Image);
      begin
         Insert (Copy, 1);
      exception
         when Assertion_Error => Put_Line ("insert into unsorted copy refused");
      end;
      Mirror (Copy);
      Insert (Copy, 1);
      Put_Line ("re-mirrored and inserted, size" & Size (Copy)'Image);
   end;

   Bump_Root (T, 1);
   Put_Line ("bump by 1 ok, root" & Root_Key (T)'Image);
   begin
      Bump_Root (T, 100);
      Put_Line ("not reached");
   exception
      when Assertion_Error => Put_Line ("postcondition of Bump_Root failed, root now" & T.Key'Image);
   end;
   Bump_Root (T, -100);

   declare
      Empty : Tree;
   begin
      Put_Line ("root of empty" & Root_Key (Empty)'Image);
   exception
      when Assertion_Error => Put_Line ("Non_Empty predicate failed for null");
   end;

   declare
      Ix : Index_Rec := Build ("evn", 0, 20, 2);
   begin
      Put ("index " & Ix.Name & ": "); Dump (Ix.Keys); New_Line;
      Delete (Ix.Keys, 10);
      Put_Line ("size after delete" & Size (Ix.Keys)'Image);
      Ix := Build ("odd", 1, 9, 2);
      Put ("index " & Ix.Name & ": "); Dump (Ix.Keys); New_Line;
      Mirror (Ix.Keys);
      begin
         Ix := (Name => "bad", Keys => Ix.Keys);
         Put_Line ("not reached");
      exception
         when Assertion_Error => Put_Line ("Index_Rec predicate failed for mirrored keys");
      end;
   end;
end Opt_Corpus3_E15_Contracts2;

--  TEST: run -gnatX0 -gnatwJ -gnata
--  OUTPUT: tree: (((( 5) 10) 20(( 25) 30( 35))) 50(( 70( 75)) 80( 90)))
--  OUTPUT: size 11 height 4 sum 490
--  OUTPUT: duplicate insert refused
--  OUTPUT: after deletes: ((( 10) 25( 30( 35))) 70(( 75) 80( 90)))
--  OUTPUT: delete of missing key refused
--  OUTPUT: mirrored copy: ((( 90) 80( 75)) 70((( 35) 30) 25( 10)))
--  OUTPUT: copy sorted FALSE, original sorted TRUE
--  OUTPUT: insert into unsorted copy refused
--  OUTPUT: re-mirrored and inserted, size 9
--  OUTPUT: bump by 1 ok, root 71
--  OUTPUT: postcondition of Bump_Root failed, root now 171
--  OUTPUT: Non_Empty predicate failed for null
--  OUTPUT: index evn: ( 0( 2( 4( 6( 8( 10( 12( 14( 16( 18( 20)))))))))))
--  OUTPUT: size after delete 10
--  OUTPUT: index odd: ( 1( 3( 5( 7( 9)))))
--  OUTPUT: Index_Rec predicate failed for mirrored keys

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: tree: (((( 5) 10) 20(( 25) 30( 35))) 50(( 70( 75)) 80( 90)))
--  OUTPUT: size 11 height 4 sum 490
--  OUTPUT: duplicate insert refused
--  OUTPUT: after deletes: ((( 10) 25( 30( 35))) 70(( 75) 80( 90)))
--  OUTPUT: delete of missing key refused
--  OUTPUT: mirrored copy: ((( 90) 80( 75)) 70((( 35) 30) 25( 10)))
--  OUTPUT: copy sorted FALSE, original sorted TRUE
--  OUTPUT: insert into unsorted copy refused
--  OUTPUT: re-mirrored and inserted, size 9
--  OUTPUT: bump by 1 ok, root 71
--  OUTPUT: postcondition of Bump_Root failed, root now 171
--  OUTPUT: Non_Empty predicate failed for null
--  OUTPUT: index evn: ( 0( 2( 4( 6( 8( 10( 12( 14( 16( 18( 20)))))))))))
--  OUTPUT: size after delete 10
--  OUTPUT: index odd: ( 1( 3( 5( 7( 9)))))
--  OUTPUT: Index_Rec predicate failed for mirrored keys
