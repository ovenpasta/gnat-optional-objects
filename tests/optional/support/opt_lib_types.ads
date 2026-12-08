--  Helper for opt_run_lib.adb: types with null inclusions declared in a
--  library package spec (see opt_run_subp.adb for the cases), and a
--  library-level optional object, finalized at the end of the program

with Opt_Payload; use Opt_Payload;

package Opt_Lib_Types is
   --  (1a) Self-recursive record type: the wrapper is declared before Tree
   --  and its access type designates an incomplete view of Tree
   type Tree is record
      Data        : Integer;
      Pay         : Counted;
      Left, Right : null or Tree;
   end record;

   --  (1c) Subtype of the same wrapper
   subtype O is null or Tree;

   --  (1b) Mutual recursion through an incomplete type
   type A;
   type B is record
      W  : Integer;
      As : null or A;
   end record;
   type A is record
      V  : Integer;
      Bs : null or B;
   end record;
   subtype OA is null or A;
   subtype OB is null or B;

   --  (1c) Record type not yet frozen at its first null inclusion
   type Rec is record
      I : Integer;
      S : String (1 .. 3);
   end record;
   subtype ORec is null or Rec;

   --  (1c) Unconstrained array type, frozen before its first null inclusion
   type Vec is array (Positive range <>) of Integer;
   Empty_Vec : constant Vec (1 .. 0) := (others => 0);
   subtype OV is null or Vec;
   type Vec_Arr is array (1 .. 4) of null or Vec;

   --  (1c) Record and array types with optional components
   type Pair is record
      First, Second : null or Tree;
   end record;
   type Arr is array (1 .. 3) of null or Tree;

   Global : O;
end Opt_Lib_Types;
