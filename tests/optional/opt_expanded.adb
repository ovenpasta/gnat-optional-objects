--  Phase 2.1: expanded code of optional wrappers declared in a subprogram,
--  for a self-recursive record type with a controlled payload (strict
--  finalization) and an unconstrained array type

with Opt_Payload; use Opt_Payload;

procedure Opt_Expanded is
   type Tree is record
      Data        : Integer;
      Pay         : Counted;
      Left, Right : null or Tree;
   end record;
   X : null or Tree;

   type Vec is array (Positive range <>) of Integer;
   V : null or Vec;
begin
   null;
end Opt_Expanded;

--  The wrapper, its access type and the specs of its Adjust and Finalize
--  procedures are declared before Tree, whose incomplete view is declared
--  first; Tree's deep adjust and finalize, and the Finalize_Address of the
--  wrapper, call the wrapper's procedures; the bodies of these are emitted
--  when Tree (resp. Vec) is frozen; no finalization collection is created
--  for the access types of the wrappers (nor is the allocation in Adjust a
--  controlled allocation), although Tree has a strictly controlled payload
--  and the access type is not at library level.
--  TEST: compile -gnatX0 -gnatG
--  WITH: support/opt_payload.ads
--  EXPECT: type opt_expanded__tree;
--  EXPECT: type opt_expanded__treeNIR is access opt_expanded__tree;
--  EXPECT: type opt_expanded__treeNI is record
--  EXPECT: _p : opt_expanded__treeNIR;
--  EXPECT: procedure opt_expanded__treeNIA (v : in out opt_expanded__treeNI);
--  EXPECT: procedure opt_expanded__treeNIF (v : in out opt_expanded__treeNI);
--  EXPECT: left : opt_expanded__treeNI;
--  EXPECT: right : opt_expanded__treeNI;
--  EXPECT: x : opt_expanded__treeNI;
--  EXPECT: procedure opt_expanded__treeDA (v : in out opt_expanded__tree; f :
--  EXPECT: opt_expanded__treeNIA (v.left);
--  EXPECT: opt_expanded__treeNIA (v.right);
--  EXPECT: procedure opt_expanded__treeDF (v : in out opt_expanded__tree; f :
--  EXPECT: opt_expanded__treeNIF (v.left);
--  EXPECT: opt_expanded__treeNIF (v.right);
--  EXPECT: opt_expanded__treeNIF (opt_expanded__treeNIFD__
--  EXPECT: freeze opt_expanded__tree [
--  EXPECT: procedure opt_expanded__treeNIA (v : in out opt_expanded__treeNI) is
--  EXPECT: opt_expanded__tree'(S
--  EXPECT: procedure opt_expanded__treeNIF (v : in out opt_expanded__treeNI) is
--  EXPECT: opt_expanded__treeDF (P
--  EXPECT: free P
--  EXPECT: type opt_expanded__vecNIR is access opt_expanded__vec;
--  EXPECT: v : opt_expanded__vecNI;
--  EXPECT: freeze opt_expanded__vec [
--  EXPECT: opt_expanded__vec'(S
--  NOT-EXPECT: collection
--  NOT-EXPECT: allocate_any
--  NOT-EXPECT: : null or
--  NOT-EXPECT: : error:
