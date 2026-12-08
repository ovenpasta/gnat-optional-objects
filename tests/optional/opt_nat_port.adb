--  Steps 2.2 to 3.1: the checks of opt_run_lib.adb (phase 2.1), which planted
--  and observed values through unchecked conversions, written with the
--  natural syntax. The types are declared in a library package spec
--  (support/opt_lib_types.ads) and used through its subtypes.

with Ada.Text_IO;   use Ada.Text_IO;
with Opt_Payload;   use Opt_Payload;
with Opt_Lib_Types; use Opt_Lib_Types;

procedure Opt_Nat_Port is
   procedure Check (Cond : Boolean; Msg : String);

   procedure Check (Cond : Boolean; Msg : String) is
   begin
      Put_Line ((if Cond then "ok   " else "FAIL ") & Msg);
   end Check;

   function Count (X : O) return Natural is
     (if X = null then 0 else 1 + Count (X.Left) + Count (X.Right));

   function Leaf (D : Integer) return Tree is
     (Data => D, Pay => <>, Left => <>, Right => <>);

   function Make (D : Integer) return O is
      R : O := Leaf (D);
   begin
      R.Left := Leaf (D + 1);
      return R;
   end Make;
begin
   --  Default null, deep copy, each payload finalized exactly once
   declare
      X : O;
   begin
      Check (X = null, "default null");
      X := Leaf (1);
      X.Left := Leaf (2);
      X.Left.Right := Leaf (3);
      Check (Count (X) = 3 and Live = 3, "built 3 nodes");
      declare
         Y : O := X;
         Z : O;
      begin
         Check (Count (Y) = 3, "initialization copies 3 nodes");
         Y.Left.Data := 20;
         Check (X.Left.Data = 2, "initialization copy is deep");
         Z := X;
         Z.Left.Right.Data := 30;
         Check (Count (Z) = 3 and X.Left.Right.Data = 3,
                "assignment copy is deep");
         Check (Live = 9, "payloads after two copies:" & Live'Image);
      end;
      Check (Live = 3, "copies released at scope exit:" & Live'Image);
      X.Left := null;
      Check (Count (X) = 1 and Live = 1, "subtree released");
      X.Left := Make (10);
      Check (Count (X) = 3 and X.Left.Data = 10, "function result assigned");
      X := X;  --  Warning: useless assignment
      Check (Count (X) = 3 and Live = 3, "self assignment");
   end;
   Check (Live = 0, "all released at scope exit:" & Live'Image);

   --  Release on exception propagation
   begin
      declare
         X : O := Leaf (1);
      begin
         X.Right := Leaf (2);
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
      Q.First.Data := 99;
      Check (P.First.Data = 1 and Count (Q.First) = 2 and Q.Second = null,
             "record copy is deep");
      AR (2) := Make (5);
      BR := AR;
      BR (2).Left.Data := 77;
      Check (AR (2).Left.Data = 6 and BR (1) = null, "array copy is deep");
      Check (Live = 8, "payloads in records and arrays:" & Live'Image);
   end;
   Check (Live = 0, "records and arrays released:" & Live'Image);

   --  Mutual recursion
   declare
      X, Y : OA;
   begin
      X := (V => 1, Bs => (W => 2, As => (V => 3, Bs => null)));
      Y := X;
      Y.Bs.As.V := 33;
      Check (X.Bs.As.V = 3 and Y.Bs.W = 2 and Y.Bs.As.Bs = null,
             "mutual recursion: deep copy");
   end;

   --  Record type not frozen at its null inclusion
   declare
      R1, R2 : ORec;
   begin
      R1 := (I => 5, S => "abc");
      R2 := R1;
      R2.S := "xyz";
      Check (R1.S = "abc" and R2.I = 5,
             "record type frozen after its null inclusion: deep copy");
   end;

   --  Optional unconstrained array
   declare
      VA : Vec_Arr;
      X  : OV;
   begin
      VA (2) := [1 .. 1000 => 7];
      VA (3) := VA (2);
      VA (3) (5) := 0;
      Check (VA (2) (5) = 7 and VA (3)'Length = 1000 and VA (1) = null,
             "optional unconstrained array: deep copy");
      X := VA (3);
      Check (X (5) = 0 and X'First = 1,
             "optional unconstrained array: bounds copied");
      X := Empty_Vec;
      Check (X /= null and then X'Length = 0, "empty array is not null");
   end;

   --  Released by the finalization of the library unit (valgrind)

   Global := Leaf (100);
   Global.Left := Make (101);
   Check (Count (Global) = 3 and Live = 3, "library-level object");
end Opt_Nat_Port;

--  TEST: run -gnatX0
--  WITH: support/opt_payload.ads support/opt_payload.adb support/opt_lib_types.ads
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
--  OUTPUT: ok   empty array is not null
--  OUTPUT: ok   library-level object

--  TEST: run -gnatX0 -O2 -gnata -gnatVa
--  WITH: support/opt_payload.ads support/opt_payload.adb support/opt_lib_types.ads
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
--  OUTPUT: ok   empty array is not null
--  OUTPUT: ok   library-level object
