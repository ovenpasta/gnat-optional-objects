--  The block of an optional object built from an aggregate (implicit
--  allocation) whose components are built in place: when a component
--  raises after other components were built, the optional parts already
--  built (here from a fresh function result, from a copy, from a nested
--  aggregate) are released with their payload before the block is freed.
--  Every position: assignment, object declaration, actual, return,
--  nested aggregate, record and array aggregates, array and record
--  components holding optionals, discriminated records, iterated and
--  others associations, and a moved component.
--
--  Payloads are counted with a controlled component; each case prints how
--  many payloads it left alive (0 expected). Ordinary controlled
--  components of the aggregate itself are put after the component that
--  raises: the compiler does not finalize the already initialized
--  ordinary controlled components of a partially built aggregate (the
--  unpatched compiler does not either, in any position).

pragma Extensions_Allowed (All_Extensions);
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Finalization;

procedure Opt_Alloc_Aggr_Partial is

   Live : Integer := 0;

   type Ctl is new Ada.Finalization.Controlled with null record;
   overriding procedure Initialize (C : in out Ctl);
   overriding procedure Adjust (C : in out Ctl);
   overriding procedure Finalize (C : in out Ctl);
   procedure Initialize (C : in out Ctl) is
   begin
      Live := Live + 1;
   end Initialize;
   procedure Adjust (C : in out Ctl) is
   begin
      Live := Live + 1;
   end Adjust;
   procedure Finalize (C : in out Ctl) is
   begin
      Live := Live - 1;
   end Finalize;

   type Tree is record
      Data        : Integer;
      Left, Right : null or Tree;
      C           : Ctl;
   end record;

   type Tree_Array is array (Positive range <>) of null or Tree;
   type Three is array (1 .. 3) of null or Tree;

   type Pair is record
      A, B : null or Tree;
   end record;

   type Holder is record
      N : Natural;
      T : Three;
      P : Pair;
      Z : null or Tree;
   end record;

   type Named (Len : Natural) is record
      Name : String (1 .. Len);
      Next : null or Tree;
      Prev : null or Tree;
   end record;

   Fail : Boolean := True;

   function Make_Leaf (D : Integer := 7) return null or Tree is
   begin
      return Tree'(Data => D, Left => null, Right => null, C => <>);
   end Make_Leaf;

   function Raise_Fn return null or Tree is
   begin
      if Fail then
         raise Constraint_Error;
      end if;
      return null;
   end Raise_Fn;

   function Raise_Int return Integer is
   begin
      if Fail then
         raise Constraint_Error;
      end if;
      return 0;
   end Raise_Int;

   function Ret return null or Tree is
   begin
      return (Data => 1, Left => Make_Leaf, Right => Raise_Fn, C => <>);
   end Ret;

   procedure Take (T : null or Tree) is
   begin
      Put_Line ("not reached" & T.Data'Image);
   end Take;

   L0 : Integer;

   procedure Start is
   begin
      L0 := Live;
   end Start;

   procedure Check (What : String) is
   begin
      Put_Line (What & ":" & Integer'Image (Live - L0));
   end Check;

   X  : null or Tree;
   TA : null or Tree_Array;
   H  : null or Holder;
   NM : null or Named;
   Y  : null or Tree := Make_Leaf (9);

begin
   Start;
   begin
      X := (Data => 1, Left => Make_Leaf, Right => Raise_Fn, C => <>);
   exception
      when Constraint_Error => Check ("assignment");
   end;

   Start;
   begin
      declare
         D : null or Tree :=
           (Data => 1, Left => Make_Leaf, Right => Raise_Fn, C => <>);
      begin
         Put_Line ("not reached" & D.Data'Image);
      end;
   exception
      when Constraint_Error => Check ("declaration");
   end;

   Start;
   begin
      Take ((Data => 1, Left => Make_Leaf, Right => Raise_Fn, C => <>));
   exception
      when Constraint_Error => Check ("actual");
   end;

   Start;
   begin
      X := Ret;
   exception
      when Constraint_Error => Check ("return");
   end;

   Start;
   begin
      X := (Data  => 1,
            Left  => (Data => 2, Left => Make_Leaf, Right => Raise_Fn,
                      C => <>),
            Right => null,
            C     => <>);
   exception
      when Constraint_Error => Check ("nested");
   end;

   Start;
   begin
      X := (Data  => 1,
            Left  => Make_Leaf,
            Right => (Data => 2, Left => Make_Leaf, Right => Raise_Fn,
                      C => <>),
            C     => <>);
   exception
      when Constraint_Error => Check ("nested after a built component");
   end;

   Start;
   begin
      X := (Data => 1, Left => Y, Right => Raise_Fn, C => <>);
   exception
      when Constraint_Error => Check ("copy");
   end;

   X := (Data => 1, Left => Make_Leaf, Right => null, C => <>);
   Start;
   begin
      X := (Data => Raise_Int, Left => Make_Leaf, Right => null, C => <>);
   exception
      when Constraint_Error => Check ("scalar raises, old value kept");
   end;
   Put_Line ("old value kept: " & Boolean'Image (X /= null));

   Start;
   begin
      TA := Tree_Array'(Make_Leaf, Make_Leaf, Raise_Fn);
   exception
      when Constraint_Error => Check ("array positional");
   end;

   Start;
   begin
      TA := Tree_Array'(1 .. 2 => Make_Leaf, 3 => Raise_Fn);
   exception
      when Constraint_Error => Check ("array named");
   end;

   Start;
   begin
      TA := Tree_Array'(for I in 1 .. 4 =>
                          (if I < 4 then Make_Leaf (I) else Raise_Fn));
   exception
      when Constraint_Error => Check ("array iterated");
   end;

   Start;
   begin
      H := (N => 1, T => (Make_Leaf, Make_Leaf, Raise_Fn), P => <>,
            Z => null);
   exception
      when Constraint_Error => Check ("array component");
   end;

   Start;
   begin
      H := (N => 1, T => (others => null), P => (A => Make_Leaf,
            B => Make_Leaf), Z => Raise_Fn);
   exception
      when Constraint_Error => Check ("record component");
   end;

   Start;
   begin
      NM := (Len => 3, Name => "abc", Next => Make_Leaf,
             Prev => Raise_Fn);
   exception
      when Constraint_Error => Check ("discriminated");
   end;

   --  The moved value is taken before the block is allocated (the order of
   --  evaluation of the components is arbitrary); it is released, not
   --  leaked, when the aggregate fails (-1: the payload of Y).

   Start;
   begin
      X := (Data => 1, Left => Raise_Fn, Right => Y'Move, C => <>);
   exception
      when Constraint_Error => Check ("moved component");
   end;
   Put_Line ("moved value kept: " & Boolean'Image (Y /= null));
   Y := Make_Leaf (9);

   --  The same aggregates when nothing raises (Y'Move transfers a payload
   --  counted before: 8 new payloads, and 1 fewer than at the start once
   --  everything is released)

   Fail := False;
   X := null;
   Start;
   X := (Data => 1, Left => Make_Leaf, Right => Raise_Fn, C => <>);
   TA := Tree_Array'(Make_Leaf, Make_Leaf, Raise_Fn);
   H := (N => 1, T => (Make_Leaf, Make_Leaf, Raise_Fn),
         P => (A => Make_Leaf, B => null), Z => Y'Move);
   NM := (Len => 3, Name => "abc", Next => Make_Leaf, Prev => Raise_Fn);
   Check ("built");
   X := null;
   TA := null;
   H := null;
   NM := null;
   Check ("released");
end Opt_Alloc_Aggr_Partial;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: assignment: 0
--  OUTPUT: declaration: 0
--  OUTPUT: actual: 0
--  OUTPUT: return: 0
--  OUTPUT: nested: 0
--  OUTPUT: nested after a built component: 0
--  OUTPUT: copy: 0
--  OUTPUT: scalar raises, old value kept: 0
--  OUTPUT: old value kept: TRUE
--  OUTPUT: array positional: 0
--  OUTPUT: array named: 0
--  OUTPUT: array iterated: 0
--  OUTPUT: array component: 0
--  OUTPUT: record component: 0
--  OUTPUT: discriminated: 0
--  OUTPUT: moved component:-1
--  OUTPUT: moved value kept: FALSE
--  OUTPUT: built: 8
--  OUTPUT: released:-1

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: assignment: 0
--  OUTPUT: declaration: 0
--  OUTPUT: actual: 0
--  OUTPUT: return: 0
--  OUTPUT: nested: 0
--  OUTPUT: nested after a built component: 0
--  OUTPUT: copy: 0
--  OUTPUT: scalar raises, old value kept: 0
--  OUTPUT: old value kept: TRUE
--  OUTPUT: array positional: 0
--  OUTPUT: array named: 0
--  OUTPUT: array iterated: 0
--  OUTPUT: array component: 0
--  OUTPUT: record component: 0
--  OUTPUT: discriminated: 0
--  OUTPUT: moved component:-1
--  OUTPUT: moved value kept: FALSE
--  OUTPUT: built: 8
--  OUTPUT: released:-1

--  TEST: run -gnatX0 -gnatp
--  VALGRIND
--  OUTPUT: assignment: 0
--  OUTPUT: declaration: 0
--  OUTPUT: actual: 0
--  OUTPUT: return: 0
--  OUTPUT: nested: 0
--  OUTPUT: nested after a built component: 0
--  OUTPUT: copy: 0
--  OUTPUT: scalar raises, old value kept: 0
--  OUTPUT: old value kept: TRUE
--  OUTPUT: array positional: 0
--  OUTPUT: array named: 0
--  OUTPUT: array iterated: 0
--  OUTPUT: array component: 0
--  OUTPUT: record component: 0
--  OUTPUT: discriminated: 0
--  OUTPUT: moved component:-1
--  OUTPUT: moved value kept: FALSE
--  OUTPUT: built: 8
--  OUTPUT: released:-1
