--  Step 3.2 (owner types) with faults: the payload raises in its N-th
--  Adjust or Finalize during assignments whose source
--  lies in storage owned by the target (N := N.Next, X.K := X.K (1).K,
--  N.Next := N.Next.Next, slices of arrays of records with optional
--  components, a variant record holding optionals). There must be no
--  invalid access and no double finalization; the target keeps a valid value. (A partial copy
--  may leak when Adjust fails, OPTIONAL_PLAN.md 4.3 decision 3, so only
--  the access errors of valgrind are checked.) Exception: when Finalize
--  raises while the target of N := N.Next (a record, standard protocol for
--  controlled types) is finalized, the assignment is abandoned and the
--  target is finalized again when it goes out of scope; GNAT does the same
--  without optional objects (RM 7.6.1(19) bounded error, see pd below), so
--  these double finalizations of the payload are counted separately. Same
--  for the components of a slice of records with a controlled payload.
--  Each assignment is first run without fault, to count the calls to
--  Adjust and Finalize that it makes, then with a fault at each of these
--  calls in turn (review 4, item 9: some positions were never reached, and
--  kind 4 raised Constraint_Error without fault, its optional being null).
--  The test fails if an assignment raises without fault, makes no call to
--  Adjust or Finalize, or if a fault is not injected during the assignment
--  or does not make it raise.

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Ctl;     use Opt_Ctl;

procedure Opt_Nat_Owner_Fault is
   type Node is record
      V    : Integer;
      P    : Opt_Ctl.C;
      Next : null or Node;
   end record;

   function Mk (A, B, C : Integer) return Node is
     (V => A, P => <>,
      Next => (V => B, P => <>, Next => (V => C, P => <>, Next => null)));

   function Length (N : null or Node) return Natural is
     (if N = null then 0 else 1 + Length (N.Next));

   type Tree;
   type Kids is array (1 .. 2) of null or Tree;
   type Tree is record
      P : Opt_Ctl.C;
      K : Kids;
   end record;

   function Leaf return Tree is (P => <>, K => (null, null));
   function Nd (A, B : null or Tree) return Tree is (P => <>, K => (A, B));

   type Cell is record
      P : Opt_Ctl.C;
      O : null or Tree;
   end record;
   type Cells is array (1 .. 3) of Cell;
   type Holder is record
      C : Cells;
   end record;

   type Shape (Kind : Boolean := False) is record
      case Kind is
         when True  => T : null or Tree;
         when False => F : Kids;
      end case;
   end record;
   type Shape_Node is record
      S    : Shape;
      Next : null or Shape_Node;
   end record;

   Raised, Done : Natural := 0;
   Stock_Errors : Natural := 0;
   Not_Reached  : Natural := 0;

   procedure Run
     (Kind        : Natural;
      Fail_Adjust : Boolean;
      At_N        : Integer;
      Has_Raised  : out Boolean;
      Reached     : out Boolean;
      Adjusts     : out Natural;
      Finalizes   : out Natural);
   --  Execute the assignment of kind Kind with a fault injected in the
   --  At_N-th call to Adjust (if Fail_Adjust) or Finalize of the payload
   --  during the assignment (none if At_N < 0). Has_Raised is set if the
   --  assignment raised an exception, Reached if the fault was injected
   --  during the assignment; Adjusts and Finalizes are the numbers of
   --  calls during the assignment.

   procedure Run
     (Kind        : Natural;
      Fail_Adjust : Boolean;
      At_N        : Integer;
      Has_Raised  : out Boolean;
      Reached     : out Boolean;
      Adjusts     : out Natural;
      Finalizes   : out Natural)
   is
      N : Node := Mk (1, 2, 3);
      X : null or Tree := Nd (Nd (Leaf, Leaf), Leaf);
      H : null or Holder :=
        Holder'(C => ((P => <>, O => Leaf), (P => <>, O => Nd (Leaf, Leaf)),
                      (P => <>, O => Nd (Nd (Leaf, Leaf), Leaf))));
      S : Shape_Node :=
        (S => (Kind => True, T => Leaf),
         Next => (S => (Kind => False, F => (Leaf, Leaf)), Next => null));
      A0 : Natural;
      F0 : Natural;
   begin
      Has_Raised := False;
      Reached    := At_N < 0;

      if Fail_Adjust then
         Fail_Adjust_At := At_N;
      else
         Fail_Fin_At := At_N;
      end if;

      A0 := Adj_Count;
      F0 := Fin_Count;

      begin
         case Kind is
            when 0 => N := N.Next;
            when 1 => X.K := X.K (1).K;
            when 2 => N.Next := N.Next.Next;
            when 3 => H.C (1 .. 2) := H.C (2 .. 3);
            when 4 => H.C (3).O.K := H.C (3).O.K (1).K;
            when others => S := S.Next;
         end case;

         Done := Done + 1;
      exception
         when others =>
            Raised := Raised + 1;
            Has_Raised := True;
      end;

      Adjusts   := Adj_Count - A0;
      Finalizes := Fin_Count - F0;

      --  The fault has been injected during the assignment

      if At_N >= 0 then
         Reached := (if Fail_Adjust then Fail_Adjust_At else Fail_Fin_At) < 0;
      end if;

      Fail_Adjust_At := -1;
      Fail_Fin_At := -1;

      --  The target is still usable

      if Length (N.Next) > 3 then
         Put_Line ("bad target");
      end if;
   exception
      when others =>
         Fail_Adjust_At := -1;
         Fail_Fin_At := -1;
   end Run;

   Adjusts, Finalizes, Calls, Ignore_A, Ignore_F : Natural;
   Has_Raised, Reached : Boolean;

begin
   for Kind in 0 .. 5 loop

      --  Number of calls to Adjust and Finalize without fault

      Run (Kind, False, -1, Has_Raised, Reached, Adjusts, Finalizes);

      if Has_Raised then
         Put_Line ("kind" & Kind'Image & " raised without fault");
      end if;

      if Adjusts = 0 or else Finalizes = 0 then
         Put_Line ("kind" & Kind'Image & " no Adjust or no Finalize");
      end if;

      --  A fault at each of these calls in turn

      for Fail_Adjust in Boolean loop
         Calls := (if Fail_Adjust then Adjusts else Finalizes);

         for At_N in 0 .. Calls - 1 loop
            declare
               E0 : constant Natural := Errors;
            begin
               Run (Kind, Fail_Adjust, At_N, Has_Raised, Reached,
                    Ignore_A, Ignore_F);

               if not Reached or else not Has_Raised then
                  Not_Reached := Not_Reached + 1;
                  Put_Line ("kind" & Kind'Image & " fault" & At_N'Image
                            & " not reached or no exception");
               end if;

               if Kind in 0 | 3 | 5 and then not Fail_Adjust then
                  Stock_Errors := Stock_Errors + (Errors - E0);
                  Errors := E0;
               end if;
            end;
         end loop;
      end loop;
   end loop;

   --  The same with a record without optional components

   declare
      type R is record
         P : Opt_Ctl.C;
      end record;
      E0 : constant Natural := Errors;
   begin
      declare
         A, B : R;
      begin
         Fail_Fin_At := 0;
         A := B;
      exception
         when others => null;
      end;

      Put_Line ("pd" & Natural'Image (Errors - E0));
      Errors := E0;
   end;

   declare
      type R is record
         P : Opt_Ctl.C;
      end record;
      type RA is array (1 .. 3) of R;
      E0 : constant Natural := Errors;
   begin
      for At_N in 0 .. 1 loop
         declare
            A : RA;
         begin
            Fail_Fin_At := At_N;
            A (1 .. 2) := A (2 .. 3);
         exception
            when others => null;
         end;
      end loop;

      Put_Line ("pd slices" & Natural'Image (Errors - E0));
      Errors := E0;
   end;

   Put_Line ("errors" & Errors'Image);
   Put_Line ("stock double finalizations" & Stock_Errors'Image);
   Put_Line ("not reached" & Not_Reached'Image);
   Put_Line ("raised " & Boolean'Image (Raised > 0));
   Put_Line ("done " & Boolean'Image (Done > 0));
end Opt_Nat_Owner_Fault;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND-ACCESS
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: pd 1
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: pd slices 2
--  OUTPUT: errors 0
--  OUTPUT: stock double finalizations 9
--  OUTPUT: not reached 0
--  OUTPUT: raised TRUE
--  OUTPUT: done TRUE

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb
--  VALGRIND-ACCESS
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: pd 1
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: DOUBLE FINALIZATION of 0
--  OUTPUT: pd slices 2
--  OUTPUT: errors 0
--  OUTPUT: stock double finalizations 9
--  OUTPUT: not reached 0
--  OUTPUT: raised TRUE
--  OUTPUT: done TRUE
