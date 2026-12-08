--  Step 2.4: null inclusions in profiles: parameters of each mode, function
--  results, defaults, expression functions, renamings, access-to-subprogram
--  types (and the conversions of their actuals), protected subprograms and
--  entries, task entries; whole values of T where "null or T" is expected
--  and the reverse, in actuals, results and component associations

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Nat_Profiles is
   procedure Check (Cond : Boolean; Msg : String);

   procedure Check (Cond : Boolean; Msg : String) is
   begin
      Put_Line ((if Cond then "ok   " else "FAIL ") & Msg);
   end Check;

   type Rec is record
      I    : Integer;
      Next : null or Rec;
   end record;

   function Mk (I : Integer) return null or Rec is
   begin
      return (I => I, Next => null);
   end Mk;

   function Mk2 (I : Integer) return null or Rec is
     (I => I, Next => Mk (I + 1));

   function Len (X : null or Rec := null) return Natural is
     (if X = null then 0 else 1 + Len (X.Next));

   function Def
     (X : null or Rec := (I => 1, Next => (I => 2, Next => null)))
      return Natural renames Len;

   function Val (X : Rec) return Integer is (X.I);

   procedure Set (X : out Rec; I : Integer);
   procedure Bump (X : in out Rec);
   procedure Clear (X : out null or Rec);

   procedure Set (X : out Rec; I : Integer) is
   begin
      X := (I => I, Next => null);
   end Set;

   procedure Bump (X : in out Rec) is
   begin
      X.I := X.I + 1;
   end Bump;

   procedure Clear (X : out null or Rec) is
   begin
      X := null;
   end Clear;

   type Op is access function (X : null or Rec) return Natural;
   type Op2 is access function (I : Integer) return null or Rec;
   F : constant Op := Len'Access;
   G : constant Op2 := Mk2'Access;

   type Pair is record
      A, B : null or Rec;
   end record;

   Store : null or Rec;

   protected Prot is
      procedure Put (X : null or Rec);
      function Get return null or Rec;
      entry Take (X : out null or Rec);
   private
      Count : Natural := 0;
   end Prot;

   protected body Prot is
      procedure Put (X : null or Rec) is
      begin
         Store := X;
         Count := Count + 1;
      end Put;

      function Get return null or Rec is (Store);

      entry Take (X : out null or Rec) when Count > 0 is
      begin
         X := Store;
         Store := null;
         Count := 0;
      end Take;
   end Prot;

   task Server is
      entry Swap (X : in out null or Rec);
   end Server;

   task body Server is
   begin
      accept Swap (X : in out null or Rec) do
         X := (I => -X.I, Next => X);
      end Swap;
   end Server;

   R : Rec := (I => 10, Next => null);
   X : null or Rec := R;
   Y : null or Rec;
   P : Pair := (A => R, B => null);
begin
   Check (Len (X) = 1 and then Len = 0 and then Def = 2
            and then Len (Mk2 (1)) = 2, "defaults, renaming");
   Check (Val (X) = 10 and then Val (Mk2 (5)) = 5,
          "optional actual for a parameter of the designated type");
   Set (X, 3);
   Bump (X);
   Check (Val (X) = 4, "optional actual for out and in out parameters");
   Check (F (G (1)) = 2 and then F (R) = 1 and then F (null) = 0,
          "access-to-subprogram calls");
   R := Mk2 (7);
   Check (R.I = 7 and then R.Next.I = 8, "optional result as a value of T");
   P.B := R.Next;
   Check (Len (P.A) = 1 and then Len (P.B) = 1 and then P.B.I = 8,
          "component association and component assignment");
   Prot.Put (Mk2 (20));
   Check (Len (Prot.Get) = 2, "protected subprograms");
   Prot.Take (Y);
   Check (Len (Y) = 2 and then Store = null, "protected entry");
   Server.Swap (Y);
   Check (Len (Y) = 3 and then Y.I = -20 and then Y.Next.I = 20,
          "task entry");
   Y := (Y with delta I => 5);
   Check (Len (Y) = 3 and then Y.I = 5, "delta aggregate");
   Clear (Y);
   Check (Y = null, "out parameter set to null");
end Opt_Nat_Profiles;

--  TEST: run -gnatX0
--  VALGRIND-TASKING
--  OUTPUT: ok   defaults, renaming
--  OUTPUT: ok   optional actual for a parameter of the designated type
--  OUTPUT: ok   optional actual for out and in out parameters
--  OUTPUT: ok   access-to-subprogram calls
--  OUTPUT: ok   optional result as a value of T
--  OUTPUT: ok   component association and component assignment
--  OUTPUT: ok   protected subprograms
--  OUTPUT: ok   protected entry
--  OUTPUT: ok   task entry
--  OUTPUT: ok   delta aggregate
--  OUTPUT: ok   out parameter set to null

--  TEST: run -gnatX0 -O2
--  VALGRIND-TASKING
--  OUTPUT: ok   defaults, renaming
--  OUTPUT: ok   optional actual for a parameter of the designated type
--  OUTPUT: ok   optional actual for out and in out parameters
--  OUTPUT: ok   access-to-subprogram calls
--  OUTPUT: ok   optional result as a value of T
--  OUTPUT: ok   component association and component assignment
--  OUTPUT: ok   protected subprograms
--  OUTPUT: ok   protected entry
--  OUTPUT: ok   task entry
--  OUTPUT: ok   delta aggregate
--  OUTPUT: ok   out parameter set to null
