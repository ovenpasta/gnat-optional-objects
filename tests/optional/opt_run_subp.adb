--  Phase 2.1: optional objects whose types are declared in the
--  declarative part of a subprogram (where the stock compiler ignores
--  the Finalizable aspect, tools/spike/e3): self-recursive record (1a),
--  mutual recursion (1b), components, objects and subtypes of declared
--  types (1c). Ported from tools/spike/e1 and e2.

with Ada.Text_IO;                use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with Ada.Unchecked_Deallocation;
with Opt_Payload;                use Opt_Payload;

procedure Opt_Run_Subp is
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

   procedure Check (Cond : Boolean; Msg : String) is
   begin
      Put_Line ((if Cond then "ok   " else "FAIL ") & Msg);
   end Check;

   --  No resolution of optional objects yet: values are planted and observed
   --  through unchecked conversions with records of the same layout. Set
   --  plants a copy of V (adjusted, i.e. deep copied, by the assignment) and
   --  frees the node allocated here.

   type Tree_Access is access Tree;
   type Peek is record
      P : Tree_Access;
   end record;
   function To_O is new Ada.Unchecked_Conversion (Peek, O);
   function To_Peek is new Ada.Unchecked_Conversion (O, Peek);
   procedure Free is new Ada.Unchecked_Deallocation (Tree, Tree_Access);

   function Ptr (X : O) return Tree_Access is (To_Peek (X).P);

   procedure Set (X : in out O; V : Tree) is
      N : Tree_Access := new Tree'(V);
   begin
      X := To_O ((P => N));
      Free (N);
   end Set;

   procedure Set_Null (X : in out O) is
   begin
      X := To_O ((P => null));
   end Set_Null;

   function Count (X : O) return Natural is
     (if Ptr (X) = null then 0
      else 1 + Count (Ptr (X).Left) + Count (Ptr (X).Right));

   function Leaf (D : Integer) return Tree is
     (Data => D, Pay => <>, Left => <>, Right => <>);

   function Make (D : Integer) return O is
      R : O;
   begin
      Set (R, Leaf (D));
      Set (Ptr (R).Left, Leaf (D + 1));
      return R;
   end Make;

   type A_Access is access A;
   type B_Access is access B;
   type Peek_A is record
      P : A_Access;
   end record;
   type Peek_B is record
      P : B_Access;
   end record;
   function To_OA is new Ada.Unchecked_Conversion (Peek_A, OA);
   function To_Peek_A is new Ada.Unchecked_Conversion (OA, Peek_A);
   function To_OB is new Ada.Unchecked_Conversion (Peek_B, OB);
   function To_Peek_B is new Ada.Unchecked_Conversion (OB, Peek_B);
   procedure Free is new Ada.Unchecked_Deallocation (A, A_Access);
   procedure Free is new Ada.Unchecked_Deallocation (B, B_Access);

   function Ptr_A (X : OA) return A_Access is (To_Peek_A (X).P);
   function Ptr_B (X : OB) return B_Access is (To_Peek_B (X).P);

   procedure Set_A (X : in out OA; V : A) is
      N : A_Access := new A'(V);
   begin
      X := To_OA ((P => N));
      Free (N);
   end Set_A;

   procedure Set_B (X : in out OB; V : B) is
      N : B_Access := new B'(V);
   begin
      X := To_OB ((P => N));
      Free (N);
   end Set_B;

   type Rec_Access is access Rec;
   type Peek_Rec is record
      P : Rec_Access;
   end record;
   function To_ORec is new Ada.Unchecked_Conversion (Peek_Rec, ORec);
   function To_Peek_Rec is new Ada.Unchecked_Conversion (ORec, Peek_Rec);
   procedure Free is new Ada.Unchecked_Deallocation (Rec, Rec_Access);

   function Ptr_Rec (X : ORec) return Rec_Access is (To_Peek_Rec (X).P);

   procedure Set_Rec (X : in out ORec; V : Rec) is
      N : Rec_Access := new Rec'(V);
   begin
      X := To_ORec ((P => N));
      Free (N);
   end Set_Rec;

   type Vec_Access is access Vec;
   type Peek_Vec is record
      P : Vec_Access;
   end record;
   function To_OV is new Ada.Unchecked_Conversion (Peek_Vec, OV);
   function To_Peek_Vec is new Ada.Unchecked_Conversion (OV, Peek_Vec);
   procedure Free is new Ada.Unchecked_Deallocation (Vec, Vec_Access);

   function Ptr_Vec (X : OV) return Vec_Access is (To_Peek_Vec (X).P);

   procedure Set_Vec (X : in out OV; V : Vec) is
      N : Vec_Access := new Vec'(V);
   begin
      X := To_OV ((P => N));
      Free (N);
   end Set_Vec;
begin
   --  Default null, deep copy, each payload finalized exactly once
   declare
      X : O;
   begin
      Check (Ptr (X) = null, "default null");
      Set (X, Leaf (1));
      Set (Ptr (X).Left, Leaf (2));
      Set (Ptr (Ptr (X).Left).Right, Leaf (3));
      Check (Count (X) = 3 and Live = 3, "built 3 nodes");
      declare
         Y : O := X;
         Z : O;
      begin
         Check (Count (Y) = 3, "initialization copies 3 nodes");
         Ptr (Ptr (Y).Left).Data := 20;
         Check (Ptr (Ptr (X).Left).Data = 2, "initialization copy is deep");
         Z := X;
         Ptr (Ptr (Ptr (Z).Left).Right).Data := 30;
         Check (Count (Z) = 3 and Ptr (Ptr (Ptr (X).Left).Right).Data = 3,
                "assignment copy is deep");
         Check (Live = 9, "payloads after two copies:" & Live'Image);
      end;
      Check (Live = 3, "copies released at scope exit:" & Live'Image);
      Set_Null (Ptr (X).Left);
      Check (Count (X) = 1 and Live = 1, "subtree released");
      Ptr (X).Left := Make (10);
      Check (Count (X) = 3 and Ptr (Ptr (X).Left).Data = 10,
             "function result assigned");
      X := X;
      Check (Count (X) = 3 and Live = 3, "self assignment");
   end;
   Check (Live = 0, "all released at scope exit:" & Live'Image);

   --  Release on exception propagation
   begin
      declare
         X : O;
      begin
         Set (X, Leaf (1));
         Set (Ptr (X).Right, Leaf (2));
         raise Program_Error;
      end;
   exception
      when Program_Error =>
         null;
   end;
   Check (Live = 0, "released on exception:" & Live'Image);

   --  Record and array with optional components
   declare
      P, Q   : Pair;
      AR, BR : Arr;
   begin
      P.First := Make (1);
      Q := P;
      Ptr (Q.First).Data := 99;
      Check (Ptr (P.First).Data = 1 and Count (Q.First) = 2
               and Ptr (Q.Second) = null,
             "record copy is deep");
      AR (2) := Make (5);
      BR := AR;
      Ptr (Ptr (BR (2)).Left).Data := 77;
      Check (Ptr (Ptr (AR (2)).Left).Data = 6 and Ptr (BR (1)) = null,
             "array copy is deep");
      Check (Live = 8, "payloads in records and arrays:" & Live'Image);
   end;
   Check (Live = 0, "records and arrays released:" & Live'Image);

   --  Mutual recursion
   declare
      X, Y : OA;
   begin
      Set_A (X, (V => 1, Bs => <>));
      Set_B (Ptr_A (X).Bs, (W => 2, As => <>));
      Set_A (Ptr_B (Ptr_A (X).Bs).As, (V => 3, Bs => <>));
      Y := X;
      Ptr_A (Ptr_B (Ptr_A (Y).Bs).As).V := 33;
      Check (Ptr_A (Ptr_B (Ptr_A (X).Bs).As).V = 3
               and Ptr_B (Ptr_A (Y).Bs).W = 2
               and Ptr_B (Ptr_A (Ptr_B (Ptr_A (Y).Bs).As).Bs) = null,
             "mutual recursion: deep copy");
   end;

   --  Record type not frozen at its null inclusion
   declare
      R1, R2 : ORec;
   begin
      Set_Rec (R1, (I => 5, S => "abc"));
      R2 := R1;
      Ptr_Rec (R2).S := "xyz";
      Check (Ptr_Rec (R1).S = "abc" and Ptr_Rec (R2).I = 5,
             "record type frozen after its null inclusion: deep copy");
   end;

   --  Optional unconstrained array
   declare
      VA : Vec_Arr;
      X  : OV;
   begin
      Set_Vec (VA (2), (1 .. 1000 => 7));
      VA (3) := VA (2);
      Ptr_Vec (VA (3)) (5) := 0;
      Check (Ptr_Vec (VA (2)) (5) = 7 and Ptr_Vec (VA (3))'Length = 1000
               and Ptr_Vec (VA (1)) = null,
             "optional unconstrained array: deep copy");
      X := VA (3);
      Check (Ptr_Vec (X) (5) = 0 and Ptr_Vec (X)'First = 1,
             "optional unconstrained array: bounds copied");
   end;
   Check (Live = 0, "end:" & Live'Image);
end Opt_Run_Subp;

--  TEST: run -gnatX0
--  WITH: support/opt_payload.ads support/opt_payload.adb
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   built 3 nodes
--  OUTPUT: ok   initialization copies 3 nodes
--  OUTPUT: ok   initialization copy is deep
--  OUTPUT: ok   assignment copy is deep
--  OUTPUT: ok   payloads after two copies: 9
--  OUTPUT: ok   copies released at scope exit: 3
--  OUTPUT: ok   subtree released
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   self assignment
--  OUTPUT: ok   all released at scope exit: 0
--  OUTPUT: ok   released on exception: 0
--  OUTPUT: ok   record copy is deep
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   payloads in records and arrays: 8
--  OUTPUT: ok   records and arrays released: 0
--  OUTPUT: ok   mutual recursion: deep copy
--  OUTPUT: ok   record type frozen after its null inclusion: deep copy
--  OUTPUT: ok   optional unconstrained array: deep copy
--  OUTPUT: ok   optional unconstrained array: bounds copied
--  OUTPUT: ok   end: 0

--  Same with optimization, assertions and validity checks
--  TEST: run -gnatX0 -O2 -gnata -gnatVa
--  WITH: support/opt_payload.ads support/opt_payload.adb
--  VALGRIND
--  OUTPUT: ok   default null
--  OUTPUT: ok   built 3 nodes
--  OUTPUT: ok   initialization copies 3 nodes
--  OUTPUT: ok   initialization copy is deep
--  OUTPUT: ok   assignment copy is deep
--  OUTPUT: ok   payloads after two copies: 9
--  OUTPUT: ok   copies released at scope exit: 3
--  OUTPUT: ok   subtree released
--  OUTPUT: ok   function result assigned
--  OUTPUT: ok   self assignment
--  OUTPUT: ok   all released at scope exit: 0
--  OUTPUT: ok   released on exception: 0
--  OUTPUT: ok   record copy is deep
--  OUTPUT: ok   array copy is deep
--  OUTPUT: ok   payloads in records and arrays: 8
--  OUTPUT: ok   records and arrays released: 0
--  OUTPUT: ok   mutual recursion: deep copy
--  OUTPUT: ok   record type frozen after its null inclusion: deep copy
--  OUTPUT: ok   optional unconstrained array: deep copy
--  OUTPUT: ok   optional unconstrained array: bounds copied
--  OUTPUT: ok   end: 0
