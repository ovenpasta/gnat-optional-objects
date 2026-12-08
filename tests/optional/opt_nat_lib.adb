--  Steps 2.2 to 3.1: the recursive structures of opt_nat_subp.adb declared in
--  a library package (support/opt_nat_trees.ads, .adb) and used there, and
--  from this client through the subtypes Opt_Tree and Opt_Node

with Ada.Text_IO;
with Opt_Nat_Trees; use Opt_Nat_Trees;

procedure Opt_Nat_Lib is
   procedure Check (Cond : Boolean; Msg : String);

   procedure Check (Cond : Boolean; Msg : String) is
   begin
      Ada.Text_IO.Put_Line ((if Cond then "ok   " else "FAIL ") & Msg);
   end Check;

   X : Opt_Tree;
   L : Opt_Node;
begin
   Run;

   Insert (X, 2);
   Insert (X, 1);
   Insert (X, 3);
   Check (Count (X) = 3 and then X.Left.Data = 1, "client: insert");
   X.Right := (Data => 4, others => <>);
   Check (Sum (X) = 7 and then X /= Mirror (X), "client: aggregate, equality");
   Global := X;
   Global.Left := Global;
   Check (Count (Global) = 5 and then Count (X) = 3, "client: global");
   for I in 1 .. 3 loop
      Append (L, I);
   end loop;
   L := Reverse_List (L);
   Check (Image (L) = " 3 2 1", "client: list");
end Opt_Nat_Lib;

--  TEST: run -gnatX0
--  WITH: support/opt_nat_trees.ads support/opt_nat_trees.adb
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   example built
--  OUTPUT: ok   example shrunk
--  OUTPUT: ok   example released
--  OUTPUT: ok   insert
--  OUTPUT: ok   mirror
--  OUTPUT: ok   deep equality
--  OUTPUT: ok   copy is deep
--  OUTPUT: ok   subtree assigned
--  OUTPUT: ok   tree assigned into its own subtree
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   list reversed
--  OUTPUT: ok   list shortened
--  OUTPUT: ok   array of optionals copied
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   record of optionals
--  OUTPUT: ok   record equality composes
--  OUTPUT: ok   mutual recursion
--  OUTPUT: ok   mutual recursion copy
--  OUTPUT: ok   client: insert
--  OUTPUT: ok   client: aggregate, equality
--  OUTPUT: ok   client: global
--  OUTPUT: ok   client: list

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_nat_trees.ads support/opt_nat_trees.adb
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   example built
--  OUTPUT: ok   example shrunk
--  OUTPUT: ok   example released
--  OUTPUT: ok   insert
--  OUTPUT: ok   mirror
--  OUTPUT: ok   deep equality
--  OUTPUT: ok   copy is deep
--  OUTPUT: ok   subtree assigned
--  OUTPUT: ok   tree assigned into its own subtree
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   list reversed
--  OUTPUT: ok   list shortened
--  OUTPUT: ok   array of optionals copied
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   record of optionals
--  OUTPUT: ok   record equality composes
--  OUTPUT: ok   mutual recursion
--  OUTPUT: ok   mutual recursion copy
--  OUTPUT: ok   client: insert
--  OUTPUT: ok   client: aggregate, equality
--  OUTPUT: ok   client: global
--  OUTPUT: ok   client: list

--  TEST: run -gnatX0 -gnata -gnatVa
--  WITH: support/opt_nat_trees.ads support/opt_nat_trees.adb
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   example built
--  OUTPUT: ok   example shrunk
--  OUTPUT: ok   example released
--  OUTPUT: ok   insert
--  OUTPUT: ok   mirror
--  OUTPUT: ok   deep equality
--  OUTPUT: ok   copy is deep
--  OUTPUT: ok   subtree assigned
--  OUTPUT: ok   tree assigned into its own subtree
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   list reversed
--  OUTPUT: ok   list shortened
--  OUTPUT: ok   array of optionals copied
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   record of optionals
--  OUTPUT: ok   record equality composes
--  OUTPUT: ok   mutual recursion
--  OUTPUT: ok   mutual recursion copy
--  OUTPUT: ok   client: insert
--  OUTPUT: ok   client: aggregate, equality
--  OUTPUT: ok   client: global
--  OUTPUT: ok   client: list

--  TEST: run -gnatX0 -gnatwa -gnatwe -gnaty
--  WITH: support/opt_nat_trees.ads support/opt_nat_trees.adb
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   example built
--  OUTPUT: ok   example shrunk
--  OUTPUT: ok   example released
--  OUTPUT: ok   insert
--  OUTPUT: ok   mirror
--  OUTPUT: ok   deep equality
--  OUTPUT: ok   copy is deep
--  OUTPUT: ok   subtree assigned
--  OUTPUT: ok   tree assigned into its own subtree
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   list reversed
--  OUTPUT: ok   list shortened
--  OUTPUT: ok   array of optionals copied
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   record of optionals
--  OUTPUT: ok   record equality composes
--  OUTPUT: ok   mutual recursion
--  OUTPUT: ok   mutual recursion copy
--  OUTPUT: ok   client: insert
--  OUTPUT: ok   client: aggregate, equality
--  OUTPUT: ok   client: global
--  OUTPUT: ok   client: list
