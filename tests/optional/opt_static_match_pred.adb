--  Static matching of subtypes that include null and have predicates: those
--  of a subtype declared by "subtype S2 is S1" are those of S1, also when S1
--  is not frozen at its declaration

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Static_Match_Pred is
   subtype S1 is null or Integer with Predicate => S1 /= 7;
   type A1 is array (1 .. 2) of S1;
   subtype S2 is S1;
   X : A1 := (1, 2);
   type A2 is array (1 .. 2) of S2;
   Y : A2 := A2 (X);
   subtype S3 is S1;
   type A3 is array (1 .. 2) of S3;
   Z : A3 := A3 (X);
   type Acc is access all S1;
   V : aliased S2 := 3;
   R : constant Acc := V'Access;

   package P is
      subtype S is S1 with Dynamic_Predicate => S /= 8;
      subtype T is S;
      subtype U is T range 1 .. 9;
      C1 : constant S;
      C2 : constant T;
      C3 : constant S range 1 .. 9;
      C4 : constant U;
   private
      C1 : constant T := 1;
      C2 : constant S := 3;
      C3 : constant U := 4;
      C4 : constant S range 1 .. 9 := null;
   end P;
   use P;
begin
   if Y (1) = 1 and then Z (2) = 2 and then R.all = 3 and then C1 = 1
     and then C2 = 3 and then C3 = 4 and then C4 = null
   then
      Put_Line ("OK");
   end if;
end Opt_Static_Match_Pred;

--  TEST: run -gnatX0
--  OUTPUT: OK
--  TEST: run -gnatX0 -gnata
--  OUTPUT: OK
